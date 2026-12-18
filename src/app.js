// Local smoke test for plugin `hello` (global `Hello`).
// Run with: z-run sdk plugin test  (or `z-run sdk run`)
console.log("hello v" + Hello.version());
console.log(Hello.hello("z-run"));
