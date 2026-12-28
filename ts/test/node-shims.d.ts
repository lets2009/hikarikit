// @types/node を入れずに、テストで使う Node 標準の API だけを型づけする（開発依存は typescript だけにするため）。
declare module 'node:fs' {
  export function readFileSync(path: string, encoding: 'utf8'): string;
  export function readFileSync(path: string): Uint8Array;
  export function readdirSync(path: string): string[];
}
declare module 'node:path' {
  export function resolve(...paths: string[]): string;
}
declare module 'node:test' {
  export function test(name: string, fn: () => void | Promise<void>): void;
}
declare module 'node:assert/strict' {
  interface Assert {
    equal(actual: unknown, expected: unknown, message?: string): void;
    deepEqual(actual: unknown, expected: unknown, message?: string): void;
    ok(value: unknown, message?: string): void;
    notEqual(actual: unknown, expected: unknown, message?: string): void;
    fail(message?: string): never;
    throws(fn: () => unknown, check?: (e: unknown) => boolean, message?: string): void;
  }
  const assert: Assert;
  export default assert;
}
declare const process: { env: { [key: string]: string | undefined } };
