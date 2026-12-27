// Upstream's test helpers import libsession, a native C++ module that CI does not build (no install
// scripts). The patch under test does not use it, so loading it yields inert placeholders; a test
// that came to depend on libsession would get nothing back and fail.
const Module = require('node:module');

const inert = () =>
  new Proxy(function () {}, {
    get: (_, key) => (key === 'then' || typeof key === 'symbol' ? undefined : inert()),
    construct: () => inert(),
    apply: () => inert(),
  });

const load = Module._load;
Module._load = function (request, ...rest) {
  return request === 'libsession_util_nodejs' ? inert() : load.call(this, request, ...rest);
};
