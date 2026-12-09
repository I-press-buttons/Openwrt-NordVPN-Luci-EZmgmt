// SPDX-License-Identifier: MIT
// Runtime state, locks and job records live in a private directory owned by
// the service (root on the router), not in world-writable /tmp. There, any
// local account could pre-create a lock or a fixed temp name and block every
// change, or plant a state file root later trusts.
'use strict';

import { readfile, lsdir, lstat, mkdir, chmod, rmdir, symlink, unlink } from 'fs';
const _cmn = require('nordvpn.common');

let fails = 0;
function ok(l, c) { if (c) printf('ok   %s\n', l); else { fails++; printf('FAIL %s\n', l); } }
function eq(l, g, w) { ok(l, sprintf('%J', g) == sprintf('%J', w)); }

// run.sh points the offline tests at a scratch directory.
ok('state dir follows NORDVPN_STATE_DIR', getenv('NORDVPN_STATE_DIR') != null &&
	_cmn.STATE_DIR == getenv('NORDVPN_STATE_DIR'));
eq('state paths live in the state dir', _cmn.state_path('apply.lock'), _cmn.STATE_DIR + '/apply.lock');

let base = _cmn.STATE_DIR + '/t_' + time();
ok('a missing state dir is created', _cmn.ensure_state_dir(base) == true);
let st = lstat(base);
ok('created as a private directory', st && st.type == 'directory' && st.mode == 0o700);
chmod(base, 0o777);
ok('a state dir others can write is tightened', _cmn.ensure_state_dir(base) == true &&
	lstat(base).mode == 0o700);
rmdir(base);
symlink('/tmp', base);
ok('a symlink in its place is refused', _cmn.ensure_state_dir(base) == false);
unlink(base);

// No production module may name a state, lock or job file under /tmp.
let root = replace(RPCD, /\/usr\/share\/rpcd\/ucode\/nordvpn\.uc$/, '');
let files = [ RPCD ];
for (let f in lsdir(root + '/usr/share/ucode/nordvpn') || [])
	push(files, root + '/usr/share/ucode/nordvpn/' + f);
for (let f in lsdir(root + '/usr/bin') || [])
	push(files, root + '/usr/bin/' + f);
let offenders = [];
for (let f in files) {
	let n = 0;
	for (let line in split(readfile(f) || '', '\n')) {
		n++;
		if (match(line, /^\s*\/\//))
			continue;
		if (match(line, /['"]\/tmp\/nordvpn[_.]/))
			push(offenders, replace(f, root, '') + ':' + n);
	}
}
eq('no state file under /tmp', offenders, []);

printf('FAILURES: %d\n', fails);
exit(fails ? 1 : 0);
