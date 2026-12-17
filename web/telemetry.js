// Loads Umami's tracker, and keeps the browser's errors until the app takes
// them for Sentry. Sends them from here if the app never takes them.
(() => {
  const config = window.telemetryConfig;
  if (!config) return;

  // Load the tracker from the site's own address, which the host forwards
  // to Umami, because ad blockers stop many requests to Umami's address.
  let tracker = null;
  if (config.umamiWebsiteId) {
    tracker = document.createElement('script');
    tracker.src = 'insights/script.js';
    tracker.dataset.websiteId = config.umamiWebsiteId;
    tracker.dataset.hostUrl = new URL('insights', document.baseURI).href;
    document.head.append(tracker);
  }

  if (!config.sentryDsn) return;

  // Keep the first errors, with their text cut short, so that one report
  // fits a keepalive request as the page closes.
  const maxErrors = 20;
  const maxTextLength = 2000;
  const errors = [];
  let report = (error) => {
    if (errors.length < maxErrors) errors.push(error);
  };
  const cut = (text) => String(text).slice(0, maxTextLength);

  const fromThrown = (thrown) => thrown instanceof Error
    ? {
      type: thrown.name,
      message: cut(thrown.message),
      stack: thrown.stack ? cut(thrown.stack) : null,
    }
    : {type: 'Error', message: cut(thrown), stack: null};

  // Listen in the capture phase, because an element's load error does not
  // bubble.
  window.addEventListener('error', (event) => {
    if (event instanceof ErrorEvent) {
      report(event.error != null
        ? fromThrown(event.error)
        : {
          type: 'Error',
          message: cut(event.message),
          stack: `at ${event.filename}:${event.lineno}:${event.colno}`,
        });
    } else if (event.target instanceof HTMLScriptElement &&
        event.target !== tracker) {
      // Report a script that did not load, but not the tracker: blockers
      // often stop it, and the site works without it.
      report({
        type: 'LoadError',
        message: `Could not load ${event.target.src}`,
        stack: null,
      });
    }
  }, true);
  window.addEventListener('unhandledrejection', (event) => {
    report(fromThrown(event.reason));
  });

  let hasAppStarted = false;
  window.earlyErrors = {
    take(handler) {
      hasAppStarted = true;
      report = handler;
      errors.splice(0).forEach(handler);
    },
  };

  const newEventId = () => crypto.randomUUID().replaceAll('-', '');

  // Send the errors that the app has not taken as one event. Its envelope
  // follows Sentry's format: https://develop.sentry.dev/sdk/envelopes/
  const sendWithoutApp = (sentOn) => {
    if (hasAppStarted || errors.length === 0) return;
    try {
      const eventId = newEventId();
      const event = {
        event_id: eventId,
        timestamp: Date.now() / 1000,
        platform: 'javascript',
        level: 'error',
        release: config.sentryRelease,
        environment: config.sentryEnvironment,
        tags: {app_started: 'not_yet', sent_on: sentOn},
        exception: {
          values: errors.splice(0).map((error) => ({
            type: error.type,
            value: error.stack
              ? `${error.message}\n${error.stack}`
              : error.message,
          })),
        },
        request: {
          url: location.origin + location.pathname,
          headers: {'User-Agent': navigator.userAgent},
        },
      };
      const envelope = [
        {
          event_id: eventId,
          sent_at: new Date().toISOString(),
          dsn: config.sentryDsn,
        },
        {type: 'event'},
        event,
      ].map((item) => JSON.stringify(item)).join('\n');
      // Use keepalive, so that the request outlives the page.
      fetch('tunnel', {method: 'POST', body: envelope, keepalive: true})
        .catch(() => {});
    } catch (_) {
      // Drop the report on any error, so that reporting never breaks the
      // page.
    }
  };
  window.addEventListener('pagehide', () => sendWithoutApp('pagehide'));
  setTimeout(() => sendWithoutApp('timeout'), 30000);
})();
