// Original vector artwork for the iPhone, widget and app icon. Regenerate with
// NODE_PATH=/path/to/node_modules node ci/companions.cjs (@resvg/resvg-js 2.6.2).
const {Resvg} = require('@resvg/resvg-js')
const fs = require('node:fs')
const ink = '#412f29', milk = '#fff9ed', leaf = '#81bd73'
const oval = (x,y,rx,ry,c,stroke=0,rotate=0) =>
  '<ellipse cx="'+x+'" cy="'+y+'" rx="'+rx+'" ry="'+ry+'" fill="'+c+'" stroke-width="'+stroke+'" transform="rotate('+rotate+' '+x+' '+y+')" />'
const path = (d,c='none',s=4.3,color=ink) => '<path d="'+d+'" fill="'+c+'" stroke="'+color+'" stroke-width="'+s+'"/>'
const pair = shape => shape+'<g transform="translate(256 0) scale(-1 1)">'+shape+'</g>'
const dot = (x,y,r,c,s=0) => oval(x,y,r,r,c,s)
const crown = path('M129 70 Q121 56 128 43 Q128 39 137 42 Q142 44 136 50 L133 61 Q145 49 169 59 Q164 69 144 70 Q161 77 158 87 Q140 89 129 77 Q115 91 99 85 Q96 77 113 70 Q94 69 87 57 Q107 50 123 62 Z',leaf)
const mouth = path('M117 141 q5 9 11 2 q6 7 11 -2','none',3.8)
const ears = (y,tint,inside) => pair(oval(77,y,25,25,tint,4.6)+dot(77,y,14,inside))
const shine = path('M74 104 Q78 96 85 93','none',6,'#ffffffa6')+dot(93,89,3,'#ffffffb0')
const headband = path('M39 140 Q33 28 128 28 Q223 28 217 140','none',15)+path('M39 140 Q33 28 128 28 Q223 28 217 140','none',7,'#776460')
const phones = pair(path('M41 112 Q25 116 28 145 Q31 168 48 165 Z','#82716e')+
  path('M48 104 Q33 105 37 137 Q40 175 58 170 Q72 168 65 135 Q62 100 48 104Z','#544448')+
  path('M45 131 Q44 116 49 114','none',4,'#b89e95'))
const sprout = path('M128 66 L129 48')+path('M129 52 Q100 56 98 32 Q120 25 129 49 Q138 21 162 28 Q160 54 129 52',leaf)
const muzzle = oval(128,146,25,18,milk)+oval(128,139,7,5,ink)
const fruit = 'M128 65 C174 50 214 83 212 137 C210 188 180 211 128 211 C76 211 46 188 44 137 C42 83 82 50 128 65Z'
const mochi = 'M128 58 C181 58 210 102 210 153 C210 194 174 210 128 210 C82 210 46 194 46 153 C46 102 75 58 128 58Z'
const star = (x,y,r,c) => '<g transform="translate('+x+' '+y+') scale('+r/30+')">'+path('M0 -30 Q6 -7 27 -4 Q30 0 27 4 Q6 7 0 30 Q-6 7 -27 4 Q-30 0 -27 -4 Q-6 -7 0 -30Z',c,4)+'</g>'
const skins = [
// id, body fill, behind, details, outline, expression, eye decorations
['tomato','#ff6956',headband,shine+crown+phones,fruit],
['bunny','#fff9f4',pair(oval(97,69,21,52,'#fff9f4',4.7,-12)+oval(97,63,10,35,'#ffb6c7',0,-12)),pair(oval(97,83,18,17,'#fff9f4'))+path('M154 70 C128 55 126 91 151 83 C168 107 183 70 161 70 Z','#ff8ca7',3.5)+dot(155,77,6,'#ffced5',3),mochi],
['frog','#95d287',ears(80,'#95d287',milk),pair(dot(78,80,18,milk)+dot(81,80,8,ink)+dot(83,77,2.3,'white'))+sprout,mochi,path('M100 130 Q128 149 156 130','none',4.5),'frog'],
['cat','#ffbf69',pair(path('M53 113 Q47 53 60 44 Q69 39 106 74Z','#ffbf69')+path('M62 91 Q59 56 66 57 L93 79Z','#ff997d',0)),pair(path('M56 99 L84 81 L98 77 L74 110Z','#ffbf69',0)+path('M65 140 l-21 -3 M63 151 l-18 5','none',3.7))+path('M113 70 L116 83 M128 67 V84 M143 70 L140 83','none',7,'#d78338'),mochi,muzzle+path('M128 140 V146 m-11 0 q5 9 11 0 q6 9 11 0','none',3.5)],
['whale','#8fc6f6',path('M180 174 Q196 115 234 119 Q243 138 226 152 Q246 160 237 176 Q218 186 180 174Z','#8fc6f6'),path('M61 181 Q128 146 195 181 Q181 205 128 207 Q79 207 61 181Z','#e9f9ff',0)+path('M120 58 Q89 44 102 33 Q119 26 120 58 M135 52 Q134 17 151 23 Q168 36 135 52','#79c3f8',3.8)+shine,mochi,path('M118 144 Q128 154 138 144')],
['bear','#cc956b',ears(72,'#cc956b','#f4c294'),pair(oval(88,87,15,13,'#cc956b'))+path('M106 63 L100 30 Q124 21 156 31 L151 64Z','#5b9b92')+path('M89 64 Q126 55 167 64 Q177 69 165 78 Q126 71 91 78 Q80 70 89 64','#7ac2a7'),mochi,muzzle+path('M128 140 V149 m-9 -1 Q128 157 137 148','none',3.5)],
['chick','#ffdb69',path('M114 66 C80 40 123 35 126 51 Q138 28 148 43 Q154 51 137 68','#ffdb69'),shine,mochi,oval(128,142,15,9,'#ff9939',3.7)],
['panda','#fffdf3',ears(68,ink,'#675654'),sprout,mochi,oval(128,140,6,4,ink)+path('M121 147 Q128 155 135 147','none',3.2),'panda'],
['berry','#ff7995','',crown+pair(path('M74 101 l2 4 M96 92 l1 4 M112 109 l0 4 M97 166 l2 4 M117 183 l1 4 M61 125 l2 4','none',4,'#fff2bb')),'M128 65 C197 45 228 94 201 148 Q169 213 128 212 Q87 213 55 148 C28 94 59 45 128 65Z'],
['penguin','#65718e',headband,path('M128 106 C166 65 200 114 196 156 Q193 206 128 207 Q63 206 60 156 C56 114 90 65 128 106Z',milk,0)+phones,mochi,path('M115 140 Q128 129 141 140 Q128 157 115 140Z','#ffba51',3.5)],
['peach','#ffb292',path('M130 75 Q139 26 182 36 Q186 63 130 75',leaf),shine+path('M130 66 Q143 79 140 94','none',4,'#d97a65'),fruit],
['moon','#b9a4ef',pair(path('M80 87 Q52 74 59 44 Q78 59 91 48 Q105 59 96 82','#f7ce63')),star(129,85,20,'#fff0ab'),mochi,path('M118 143 Q128 150 138 143'),'sleep'],
['dog','#fff1cb','',pair(path('M86 74 Q69 49 44 74 Q17 108 33 140 Q56 158 70 122 Q84 93 86 74Z','#b47b55'))+oval(101,91,13,8,'#bc7f53',0,-25),mochi,muzzle+path('M120 146 V154 Q129 167 136 154 V146Z','#ff98a3',3.3)+mouth],
['seal','#cdf1e8',headband,phones+pair(path('M65 149 l-14 -3 M65 157 l-12 3','none',3)),mochi,muzzle+mouth,'sleep'],
['pudding','#ffe39a','',path('M57 109 Q66 58 86 58 L168 58 Q189 58 199 109 Q188 117 179 109 V126 Q169 140 161 124 V105 Q138 115 108 105 Q76 117 57 109Z','#c77e42',4)+dot(133,44,18,'#ff645a',4)+path('M132 39 Q132 21 153 15','none',4),'M86 58 H168 Q190 59 199 111 L213 169 Q220 211 128 211 Q36 211 43 169 L57 111 Q65 59 86 58Z',path('M119 146 Q128 155 137 146')]
]
const art = ([id,fill,back,front,shape,smile=mouth,eyes])=>{
  const eye = eyes==='sleep' ? path('M85 131 q9 8 18 0','none',4.5) :
    (eyes==='panda'? oval(95,130,18,21,ink,0,30):'')+oval(95,131,6.6,9,ink)+dot(96,128,2.2,milk)
  return '<g stroke="'+ink+'" stroke-linecap="round" stroke-linejoin="round">'+
    oval(128,225,85,9,'#623a2416')+back+
    pair(oval(90,207,18,14,ink,3,-22))+
    path(shape,fill,5)+
    '<clipPath id="body">'+path(shape,'white',0)+'</clipPath><g clip-path="url(#body)">'+path('M31 130 Q66 200 134 198 Q207 196 222 122 V230 H25Z','#82413c22',0)+'</g>'+
    front+
    pair(oval(77,eyes==='frog'?133:148,13,7,'#ff807f9c')+(eyes==='frog'?'':eye))+
    smile+pair(path('M78 171 C64 194 100 195 102 176',fill,4))+'</g>'
}
function render(svg,width,background) {
  const doc = '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'+svg+'</svg>'
  return new Resvg(doc,{fitTo:{mode:'width',value:width},background}).render().asPng()
}
const info = {version:1,author:'xcode'}
const catalog = 'Shared/Companions.xcassets'
fs.mkdirSync(catalog,{recursive:true})
fs.writeFileSync(catalog+'/Contents.json',JSON.stringify({info})+'\n')
for(const item of skins) {
  const name='Buddy-'+item[0]
  const dir = catalog+'/'+name+'.imageset/'
  fs.mkdirSync(dir,{recursive:true})
  fs.writeFileSync(dir+name+'.png',render(art(item),720))
  fs.writeFileSync(dir+'Contents.json',JSON.stringify({images:[{idiom:'universal',filename:name+'.png',scale:'1x'}],info})+'\n')
}
// Encode the icon as RGB to comply with App Store alpha restrictions.
const {execFileSync} = require('node:child_process')
const icon = render('<g transform="translate(-3 1) scale(1.02)">'+art(skins[0])+'</g>',1024,'#fff0d8')
execFileSync('convert',['png:-','-strip','PNG24:Pomodoro/Assets.xcassets/AppIcon.appiconset/AppIcon.png'],{input:icon})
