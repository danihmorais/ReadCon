// Run with pdf-lib installed and pass an output path for the independent render check.
const fs = require('node:fs')
const assert = require('node:assert/strict')
globalThis.PDFLib = require('pdf-lib')
require('../web/pdf_vectors.js')
async function check() {
 const pdf=await PDFLib.PDFDocument.create()
 const ink=[],texts=[],sizes=[]
 for(const crop of [false,true]) for(const angle of [0,90,180,270]){
   const p=pdf.addPage([500,700])
   if(crop)p.setCropBox(37,81,400,580)
   p.setRotation(PDFLib.degrees(angle))
   const {width:w,height:h}=p.getCropBox()
   const [width,height]=angle%180?[h,w]:[w,h]
   sizes.push([width,height])
   const page=sizes.length
   ink.push({page,points:[[.2,.25],[.4,.25]],width:5,color:0xffff0000})
   texts.push({page,x:40,y:25,width:120,text:'Teste',fontSize:16,color:0xff000000})
 }
 const src=await pdf.save()
 assert.equal(await readconPdfStamps(src,[0]),null)
 const bytes=await readconPdfVectors(src,JSON.stringify({ink,texts,shapes:[]}))
 const session=await readconPdfStamps(bytes,sizes.map((_,i)=>i))
 for(const [i,[w,h]] of sizes.entries())await session.add(i,Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAB4AAAAMCAIAAAD6TJplAAAAHElEQVR4nGNkYPjPQBvARCNzR40eNXrU6EFkNAB0bwEXvcBE1QAAAABJRU5ErkJggg==','base64'),.6*w,.3*h,30,12)
 const output = await session.save()
 const result = await PDFLib.PDFDocument.load(output)
 assert.equal(result.getPageCount(), 8)
 if (process.argv[2]) fs.writeFileSync(process.argv[2], output)
}
check()
