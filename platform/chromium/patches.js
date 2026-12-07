// dom polyfills
class HTMLDocument {
	currentScript = {
		src: chrome.runtime.getURL("/js/background.sw.js"),
	};
	title = "uBlock X Panxcz Background Page";

	createElement(type) {
		throw new TypeError("HTMLDocument.createElement is not implemented");
	}
}

globalThis.requestIdleCallback = function (cb) {
	var start = Date.now();
	return setTimeout(function () {
		cb({
			didTimeout: false,
			timeRemaining: function () {
				return Math.max(0, 50 - (Date.now() - start));
			},
		});
	}, 1);
};
globalThis.cancelIdleCallback = function (id) {
	clearTimeout(id);
};

globalThis.HTMLDocument = HTMLDocument;
globalThis.Element = class {};
globalThis.document = new HTMLDocument();
globalThis.window = globalThis;

// browserAction
chrome.browserAction = chrome.action;
let oldSetIcon = chrome.browserAction.setIcon;
chrome.browserAction.setIcon = (...args) => {
	if (args[0].path) {
		args[0].path = Object.fromEntries(
			Object.entries(args[0].path).map(([a, b]) => [a, "/" + b])
		);
	}
	oldSetIcon(...args);
};

// scripting/css
chrome.tabs.executeScript = (id, details, cb) => {
	let target = { tabId: id };
	if (typeof details.frameId === "number") target.frameIds = [details.frameId];
	else if (details.allFrames) target.allFrames = true;

	let injectImmediately = details.runAt === "document_start";
	let callback = (r) => cb(Array.isArray(r) ? r.map((x) => x && x.result) : r);
	let failed = () => cb(undefined);

	if (details.file && typeof details.file === "string") {
		chrome.scripting
			.executeScript({ target, files: [details.file], injectImmediately })
			.then(callback, failed);
	} else if (details.code && typeof details.code === "string") {
		if (globalThis.__ubo_hasUserScripts !== true) {
			// userScripts is not enabled yet; scriptlet injection is skipped
			// rather than throwing. It becomes available once the user enables
			// "Allow User Scripts".
			failed();
			return;
		}
		chrome.userScripts
			.execute({
				target,
				js: [{ code: details.code }],
				injectImmediately,
			})
			.then(callback, failed);
	} else {
		console.error(id, details);
		throw new Error("failed to executeScript");
	}
};
chrome.tabs.insertCSS = (id, details, cb) => {
	let target = { tabId: id };
	if (typeof details.frameId === "number") target.frameIds = [details.frameId];
	else if (details.allFrames) target.allFrames = true;

	chrome.scripting
		.insertCSS({
			target,
			css: details.code,
			origin: details.cssOrigin.toUpperCase(),
		})
		.then(cb, () => cb());
};
chrome.tabs.removeCSS = (id, details, cb) => {
	let target = { tabId: id };
	if (typeof details.frameId === "number") target.frameIds = [details.frameId];
	else if (details.allFrames) target.allFrames = true;

	chrome.scripting
		.removeCSS({
			target,
			css: details.code,
			origin: details.cssOrigin.toUpperCase(),
		})
		.then(cb, () => cb());
};

self.browser = self.chrome;

// keepalive. works because chrome treats this as a browser-side function call
// and pushes keepalive for it. cheaper than offscreen document which is
// guaranteed to work
setInterval(() => {
	chrome.runtime.getPlatformInfo().catch(() => {});
}, 20 * 1000);

// async webRequestBlocking is gated behind Manifest::IsPolicyLocation() directly,
// so --allowlisted-extension-id installs don't support it. the only way to check
// whether it's available is not available syncly. assume it's available for the
// 1 call before we can check
globalThis.__ubo_canAsyncBlock = undefined;
globalThis.__ubo_canBlock = undefined;
globalThis.__ubo_installType = undefined;
let getSelfPromise = chrome.management
	.getSelf()
	.then((info) => {
		globalThis.__ubo_canAsyncBlock = info.installType === "admin";
		globalThis.__ubo_installType = info.installType;
	})
	.catch(() => {});

function checkUserScripts() {
	try {
		chrome.userScripts.getScripts().catch(() => {});
		return true;
	} catch {
		return false;
	}
}

function tryEnableUserScripts() {
	try {
		return chrome.userScripts.configureWorld({ csp: "", messaging: true }).then(
			() => true,
			() => false
		);
	} catch {
		return Promise.resolve(false);
	}
}

globalThis.__ubo_preinit = async () => {
	await getSelfPromise;

	// Probe whether webRequestBlocking is actually granted. If the extension
	// was sideloaded (drag-dropped CRX, or Load unpacked without the
	// allowlist flag), Chrome does not grant it and every blocking listener
	// would throw. The engine can still run in observe-only mode so the popup
	// and logger work, but no requests can be cancelled.
	if ( globalThis.__ubo_canBlock === undefined ) {
		try {
			const probe = () => {};
			chrome.webRequest.onBeforeRequest.addListener(
				probe,
				{ urls: ["http://*/*"] },
				["blocking"]
			);
			chrome.webRequest.onBeforeRequest.removeListener(probe);
			globalThis.__ubo_canBlock = true;
		} catch {
			globalThis.__ubo_canBlock = false;
		}
	}

	// Don't block startup forever on userScripts. Network and cosmetic
	// filtering do not depend on it; only scriptlet injection does. Try
	// a few times synchronously, then continue and keep retrying in the
	// background so it picks up as soon as the user enables the toggle.
	let waits = 0;
	while ( !checkUserScripts() && waits < 6 ) {
		chrome.browserAction.setBadgeText({ text: "!" });
		chrome.browserAction.setBadgeBackgroundColor({ color: "#FC0" });
		await new Promise((r) => setTimeout(r, 1000 * 5));
		waits += 1;
	}
	if ( checkUserScripts() && await tryEnableUserScripts() ) {
		globalThis.__ubo_hasUserScripts = true;
		chrome.browserAction.setBadgeText({ text: "" });
		return;
	}

	// Keep retrying in the background. The engine is already running; this
	// only enables scriptlet injection retroactively.
	const retryUserScripts = async () => {
		if ( checkUserScripts() && await tryEnableUserScripts() ) {
			globalThis.__ubo_hasUserScripts = true;
			chrome.browserAction.setBadgeText({ text: "" });
			return;
		}
		setTimeout(retryUserScripts, 1000 * 15);
	};
	setTimeout(retryUserScripts, 1000 * 15);
};
