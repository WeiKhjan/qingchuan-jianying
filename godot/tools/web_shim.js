// Feeds the engine its two big files from small gzipped parts (see web_build.sh).
(function () {
	var M = /*MANIFEST*/null;
	var q = new URLSearchParams(location.search).get('tex');
	var fmt = q;
	if (fmt !== 's3tc' && fmt !== 'etc2') {
		var gl = document.createElement('canvas').getContext('webgl2');
		fmt = gl && gl.getExtension('WEBGL_compressed_texture_s3tc') ? 's3tc' : 'etc2';
	}
	window.__QC = { tex: fmt, sizes: { 'index.pck': M[fmt].size, 'index.wasm': M.wasm.size }, bytes: (M[fmt].gz || 0) + (M.wasm.gz || 0) };
	var realFetch = window.fetch.bind(window);
	function joined(prefix, entry, type) {
		var i = 0, reader = null;
		var src = new ReadableStream({
			pull: async function (ctrl) {
				for (;;) {
					if (!reader) {
						if (i >= entry.n) { ctrl.close(); return; }
						var r = await realFetch(prefix + String(i).padStart(2, '0') + '?v=' + entry.v);
						if (!r.ok) { throw new Error('Could not load ' + prefix + i); }
						reader = r.body.getReader(); i++;
					}
					var c = await reader.read();
					if (c.done) { reader = null; continue; }
					ctrl.enqueue(c.value); return;
				}
			}
		});
		return new Response(src.pipeThrough(new DecompressionStream('gzip')), {
			status: 200, headers: { 'Content-Type': type, 'Content-Length': String(entry.size) }
		});
	}
	window.fetch = function (input, init) {
		var url = typeof input === 'string' ? input : (input && input.url) || String(input);
		var path = url.split('?')[0];
		if (/index\.pck$/.test(path)) { return Promise.resolve(joined('d/pck-' + fmt + '.', M[fmt], 'application/octet-stream')); }
		if (/index\.wasm$/.test(path)) { return Promise.resolve(joined('d/wasm.', M.wasm, 'application/wasm')); }
		return realFetch(input, init);
	};
})();
