Zig build package for [inkcpp](https://github.com/JBenda/inkcpp.git)

### Compiling .ink files
`.ink` files cannot be read directly. [inklecate](https://github.com/inkle/ink/releases) converts `.ink` -> `.json`. Inkcpp compiler converts `.json` -> `.bin`.
You can find inklecate and the commandline compiler in [inkcpp releases](https://github.com/JBenda/inkcpp/releases) as "{os}-cl.zip".

`zig build inkcl -Dinklecate=.. -Dinkfile=..` compiles .ink files without any other dependencies.

### Tests
Tests closely follow `inkcpp/inkcpp_c/tests`.