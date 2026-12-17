// 从打包后的前端 JS 中提取字符串常量里的接口路径与 URL
import { readFileSync } from 'node:fs';

const file = process.argv[2] ?? 'recon/raw/index-ioCbvXQp.js';
const src = readFileSync(file, 'utf8');
const literal = /(["'`])((?:\\.|(?!\1)[^\\]){1,300})\1/g;
const out = new Set();
let m;
while ((m = literal.exec(src))) {
  const v = m[2];
  if (/\/v\d+\/|^\/api|\/api\/|https?:\/\//.test(v) && !/w3\.org|vuejs\.org|momentjs\.com/.test(v)) {
    out.add(v);
  }
}
console.log([...out].sort().join('\n'));
