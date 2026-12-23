#!/usr/bin/env python3
"""Remplace le « service worker » de l'export web de Godot par une version qui va
d'abord chercher la nouvelle version du jeu sur Internet.

    python3 game/tools/preparer_pages.py build/web

Celui de Godot sert d'abord la copie gardée sur l'appareil : après une mise à jour du
site, on continuait à voir l'ancienne version, même en rechargeant la page. Celui-ci :
- télécharge d'abord la version en ligne, et n'utilise la copie qu'hors connexion ;
- s'active tout de suite et efface les anciennes copies ;
- recharge une fois la page si elle venait d'une ancienne copie.
"""
import json, re, sys
from pathlib import Path

folder = Path(sys.argv[1] if len(sys.argv) > 1 else "build/web")
sw_path = folder / "index.service.worker.js"
godot_sw = sw_path.read_text(encoding="utf-8")
version = re.search(r"const CACHE_VERSION = '([^']*)'", godot_sw).group(1)
cached = json.loads(re.search(r"const CACHED_FILES = (\[.*?\]);", godot_sw).group(1))
cacheable = json.loads(re.search(r"const CACHEABLE_FILES = (\[.*?\]);", godot_sw).group(1))

sw = """// Service worker du jeu (fabriqué par game/tools/preparer_pages.py).
// La version en ligne d'abord, la copie sur l'appareil seulement hors connexion.
const CACHE_PREFIX = 'gardiens-';
const OLD_PREFIXES = ['Les Gardiens du -sw-cache-'];
const CACHE_NAME = CACHE_PREFIX + %(version)s;
const PRECACHE = %(cached)s;
const FILES = PRECACHE.concat(%(cacheable)s);
const OFFLINE_URL = 'index.offline.html';

self.addEventListener('install', (event) => {
	self.skipWaiting();
	event.waitUntil(caches.open(CACHE_NAME).then((cache) => cache.addAll(PRECACHE)).catch(() => {}));
});

self.addEventListener('activate', (event) => {
	event.waitUntil((async () => {
		const keys = await caches.keys();
		const old = keys.filter((k) => k !== CACHE_NAME && (k.startsWith(CACHE_PREFIX) || OLD_PREFIXES.some((p) => k.startsWith(p))));
		await Promise.all(old.map((k) => caches.delete(k)));
		await self.clients.claim();
		if (old.length > 0) {
			// La page affichée venait d'une ancienne copie : on la recharge une fois.
			const windows = await self.clients.matchAll({ type: 'window' });
			windows.forEach((w) => w.navigate(w.url).catch(() => {}));
		}
	})());
});

self.addEventListener('fetch', (event) => {
	const request = event.request;
	if (request.method !== 'GET' || !request.url.startsWith(self.registration.scope)) {
		return;
	}
	const name = request.url.slice(self.registration.scope.length).split('?')[0] || 'index.html';
	const isPage = request.mode === 'navigate';
	if (!isPage && !FILES.includes(name)) {
		return;
	}
	event.respondWith((async () => {
		const cache = await caches.open(CACHE_NAME);
		try {
			const response = await fetch(request, { cache: 'no-cache' });
			if (response.ok) {
				cache.put(isPage ? 'index.html' : name, response.clone());
			}
			return response;
		} catch (err) {
			const copy = await cache.match(isPage ? 'index.html' : name);
			return copy || (isPage ? cache.match(OFFLINE_URL) : Response.error());
		}
	})());
});
""" % {"version": json.dumps(version), "cached": json.dumps(cached), "cacheable": json.dumps(cacheable)}
sw_path.write_text(sw, encoding="utf-8")
print("%s : service worker « en ligne d'abord » (version %s)" % (sw_path, version))
