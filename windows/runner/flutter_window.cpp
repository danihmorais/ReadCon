#include "flutter_window.h"

#include <thread>
#include <optional>

#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Graphics.Imaging.h>
#include <winrt/Windows.Media.Ocr.h>
#include <winrt/Windows.Storage.Streams.h>
#include <winrt/base.h>

#include "flutter/generated_plugin_registrant.h"

namespace {

class ScopedMtaApartment {
 public:
  ScopedMtaApartment() {
    winrt::init_apartment(winrt::apartment_type::multi_threaded);
  }

  ~ScopedMtaApartment() { winrt::uninit_apartment(); }
};

}  // namespace

void FlutterWindow::HandleOcrCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto* bytes =
      std::get_if<std::vector<uint8_t>>(call.arguments());
  if (call.method_name() != "recognize" || bytes == nullptr ||
      bytes->empty()) {
    result->Error("invalid_image", "Expected non-empty image bytes.");
    return;
  }

  auto image_bytes = *bytes;
  auto response =
      std::make_shared<
          std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>>(
          std::move(result));
  try {
    ocr_threads_.emplace_back(
        [image_bytes = std::move(image_bytes), response]() mutable {
          auto& result = *response;
          try {
            ScopedMtaApartment apartment;
            auto stream =
                winrt::Windows::Storage::Streams::InMemoryRandomAccessStream();
            auto writer = winrt::Windows::Storage::Streams::DataWriter(stream);
            writer.WriteBytes(winrt::array_view<const uint8_t>(
                image_bytes.data(), image_bytes.data() + image_bytes.size()));
            writer.StoreAsync().get();
            writer.DetachStream();
            stream.Seek(0);

            auto decoder =
                winrt::Windows::Graphics::Imaging::BitmapDecoder::CreateAsync(
                    stream)
                    .get();
            auto bitmap = decoder.GetSoftwareBitmapAsync().get();
            auto engine =
                winrt::Windows::Media::Ocr::OcrEngine::
                    TryCreateFromUserProfileLanguages();
            if (!engine) {
              result->Error(
                  "ocr_language_unavailable",
                  "Install an OCR language in Windows Settings and select it "
                  "as a preferred language.");
              result.reset();
              return;
            }
            auto recognized = engine.RecognizeAsync(bitmap).get();
            result->Success(
                flutter::EncodableValue(winrt::to_string(recognized.Text())));
            result.reset();
          } catch (const winrt::hresult_error& error) {
            if (result) {
              result->Error("ocr_failed", winrt::to_string(error.message()));
              result.reset();
            }
          } catch (const std::exception& error) {
            if (result) {
              result->Error("ocr_failed", error.what());
              result.reset();
            }
          }
        });
  } catch (const std::exception& error) {
    if (*response) {
      (*response)->Error("ocr_failed", error.what());
      response->reset();
    }
  }
}

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  ocr_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "app.readcon.reader/ocr",
          &flutter::StandardMethodCodec::GetInstance());
  ocr_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<
                 flutter::MethodResult<flutter::EncodableValue>> result) {
        HandleOcrCall(call, std::move(result));
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  for (auto& worker : ocr_threads_) {
    if (worker.joinable()) {
      worker.join();
    }
  }
  ocr_threads_.clear();
  ocr_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
