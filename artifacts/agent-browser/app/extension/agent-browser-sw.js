// The agent-browser CLI evaluates calls to the tabs and tabGroups APIs in this
// service worker over CDP. Calling an extension API now and then keeps the
// worker alive, so the CLI can always find it.
setInterval(() => chrome.runtime.getPlatformInfo(), 20_000);
