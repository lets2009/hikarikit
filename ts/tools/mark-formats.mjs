// dist/esm と dist/cjs に、それぞれの形式（module / commonjs）を示す package.json を置く。
// （ts/package.json は "type": "module" なので、CommonJS 側だけ明示が要る）
import { mkdirSync, writeFileSync } from 'node:fs';

for (const [dir, type] of [['dist/esm', 'module'], ['dist/cjs', 'commonjs']]) {
  mkdirSync(dir, { recursive: true });
  writeFileSync(`${dir}/package.json`, JSON.stringify({ type }) + '\n');
}
