'use strict';
const dep = require('./dep.cjs');
const assert = require('assert');
const util = require('util');
const cp = require('child_process');
assert.strictEqual(dep.f(), 2);
