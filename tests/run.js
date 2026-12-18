// Lanzador de pruebas del addon fuera del juego (fengari = Lua en JavaScript).
//   node run.js archivo_test.lua [otro_test.lua ...]   ejecuta esas pruebas
//   node run.js --all                                  sintaxis de todos los .lua + todas las pruebas
const fs = require('fs');
const path = require('path');
const { lua, lauxlib, lualib, to_luastring } = require('fengari');

const testsDir = __dirname;
const addonDir = path.resolve(testsDir, '..');

function addonFiles() {
  const toc = fs.readFileSync(path.join(addonDir, 'PvPCompass.toc'), 'utf8');
  return toc.split(/\r?\n/).map(s => s.trim()).filter(s => s.endsWith('.lua'))
    .map(name => ({ name, src: fs.readFileSync(path.join(addonDir, name), 'utf8') }));
}

function syntaxCheck() {
  const lp = require('luaparse');
  let bad = 0;
  for (const f of fs.readdirSync(addonDir).filter(f => f.endsWith('.lua'))) {
    try { lp.parse(fs.readFileSync(path.join(addonDir, f), 'utf8'), { luaVersion: '5.1' }); }
    catch (e) { bad++; console.log('FAIL sintaxis ' + f + ': ' + e.message); }
  }
  if (!bad) console.log('OK   sintaxis de todos los .lua');
  return bad;
}

function setGlobalString(L, name, value) {
  lua.lua_pushstring(L, to_luastring(value));
  lua.lua_setglobal(L, to_luastring(name));
}

function runTestFile(file) {
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  setGlobalString(L, '__mock', fs.readFileSync(path.join(testsDir, 'wowmock.lua'), 'utf8'));
  lua.lua_newtable(L);
  addonFiles().forEach((f, i) => {
    lua.lua_newtable(L);
    lua.lua_pushstring(L, to_luastring(f.name)); lua.lua_setfield(L, -2, to_luastring('name'));
    lua.lua_pushstring(L, to_luastring(f.src)); lua.lua_setfield(L, -2, to_luastring('src'));
    lua.lua_rawseti(L, -2, i + 1);
  });
  lua.lua_setglobal(L, to_luastring('__files'));
  const chunks = [
    ['harness.lua', fs.readFileSync(path.join(testsDir, 'harness.lua'), 'utf8')],
    [path.basename(file), fs.readFileSync(file, 'utf8')],
  ];
  console.log('== ' + path.basename(file));
  for (const [name, src] of chunks) {
    if (lauxlib.luaL_loadbuffer(L, to_luastring(src), null, to_luastring('@' + name)) !== 0 ||
        lua.lua_pcall(L, 0, 0, 0) !== 0) {
      console.log('FAIL ' + name + ': ' + lua.lua_tojsstring(L, -1));
      return 1;
    }
  }
  lua.lua_getglobal(L, to_luastring('__fails'));
  const fails = lua.lua_tointeger(L, -1);
  lua.lua_getglobal(L, to_luastring('__passes'));
  const passes = lua.lua_tointeger(L, -1);
  console.log(`-- ${passes} PASS, ${fails} FAIL`);
  return fails;
}

let files = process.argv.slice(2);
let fails = 0;
if (files[0] === '--all') {
  fails += syntaxCheck();
  files = fs.readdirSync(testsDir).filter(f => f.endsWith('_test.lua')).map(f => path.join(testsDir, f));
}
for (const f of files) fails += runTestFile(path.resolve(f));
console.log(fails ? `TOTAL: ${fails} FAIL` : 'TOTAL: todo PASS');
process.exit(fails ? 1 : 0);
