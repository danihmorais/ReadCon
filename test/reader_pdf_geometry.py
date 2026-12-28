"""Run with PyMuPDF and the output of reader_pdf_geometry.cjs."""
import sys
import fitz

with fitz.open(sys.argv[1]) as pdf:
    assert len(pdf) == 8
    for page in pdf:
        pix = page.get_pixmap()
        w, h = pix.width, pix.height
        for cx, cy, color in [
            (w * .3, h * .25, (255, 0, 0)),
            (w * .6 + 15, h * .7 - 6, (0, 0, 255)),
        ]:
            points = [(x, y) for y in range(h) for x in range(w)
                      if pix.pixel(x, y) == color]
            assert points, (page.number, color)
            for axis, expected in enumerate((cx, cy)):
                center = sum(p[axis] for p in points) / len(points) + .5
                assert abs(center - expected) < 1, (page.number, center, expected)
        assert any(pix.pixel(x, y)[0] < 60
                   for y in range(24, 46) for x in range(40, 90))
