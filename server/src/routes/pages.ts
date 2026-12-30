import { Hono } from 'hono'
import { html } from 'hono/html'
import { secureHeaders } from 'hono/secure-headers'

type Content = ReturnType<typeof html>

const UPDATED = '30 December 2026'

const page = (title: string, content: Content) => html`<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>${title} - holloww</title>
    <style>
      :root { color-scheme: light dark; }
      body { max-width: 40rem; margin: 0 auto; padding: 2rem 1.25rem 4rem; font: 1rem/1.6 system-ui, sans-serif; }
      nav { display: flex; flex-wrap: wrap; gap: 0 1.25rem; }
      nav a { padding: 0.5rem 0; }
      h1, h2 { line-height: 1.25; }
      h2 { margin-top: 2rem; font-size: 1.2rem; }
      li { margin: 0.4rem 0; }
      a { overflow-wrap: anywhere; }
    </style>
  </head>
  <body>
    <nav aria-label="Pages">
      <a href="/privacy">Privacy</a>
      <a href="/terms">Terms</a>
      <a href="/contact">Contact and takedown</a>
    </nav>
    <main>
      <h1>${title}</h1>
      ${content}
      <p>Last updated ${UPDATED}.</p>
    </main>
  </body>
</html>`

// The comments stop Cloudflare from replacing the address with a script, which our headers block.
const emailLink = (address: string) =>
  html`<!--email_off--><a href="mailto:${address}">${address}</a><!--/email_off-->`

const privacy = (contact: string) => html`
  <p>holloww is a manga reader run by one person. This page says what it stores about you and who else sees it.</p>

  <h2>What we store</h2>
  <ul>
    <li>Your email address, a name made from the part before the @, and a hash of your password. We cannot read your password.</li>
    <li>Your library, categories, reading history and page progress, so your devices show the same thing.</li>
    <li>For each signed-in device: its IP address, the software name it reports, and when it signed in.</li>
  </ul>
  <p>There are no ads, no analytics and no tracking. We do not sell your data or use it for anything except running holloww.</p>

  <h2>Who else handles it</h2>
  <ul>
    <li>Neon stores the database in Singapore.</li>
    <li>Cloudflare passes traffic between the app and our server, and sees your IP address.</li>
    <li>Resend delivers the emails with your sign-up and password codes.</li>
    <li>The manga sites send cover and page images straight to your device, so they see your IP address and which images you load. Searches and chapter lists go through our server, so the sites do not see who asked.</li>
    <li>GitHub hosts the downloads. The app asks it for the latest version when it starts, so GitHub sees your IP address, but nothing about your account.</li>
  </ul>

  <h2>How long we keep it</h2>
  <ul>
    <li>Your account data stays until you delete your account.</li>
    <li>Sign-ups that never enter the emailed code are removed after 7 days.</li>
    <li>Deleting your account in the app's settings removes all of it from the database at once. Backups can hold a copy for up to 14 more days.</li>
  </ul>

  <h2>Your choices</h2>
  <p>To get a copy of your data, correct it, or ask a question, write to ${emailLink(contact)}.</p>
`

const terms = (contact: string) => html`
  <p>By creating an account you agree to these terms.</p>

  <h2>What holloww is</h2>
  <p>holloww shows manga that other websites publish and keeps your library in sync. It does not host manga images. We have no connection to those websites, and a source can stop working or be removed at any time.</p>

  <h2>Using it</h2>
  <ul>
    <li>Use it for your own reading, and follow the law where you live.</li>
    <li>Do not collect content in bulk, get around the limits, or disturb the service or the source websites.</li>
    <li>Keep your password to yourself. One account is for one person.</li>
  </ul>
  <p>We can block accounts that break these rules.</p>

  <h2>No guarantees</h2>
  <p>holloww is free and run by one person. It can be slow, lose data or shut down. As far as the law allows, we are not liable for damage from using it.</p>

  <h2>Changes</h2>
  <p>If these terms change, the date below changes too. Questions go to ${emailLink(contact)}.</p>
`

const contactPage = (contact: string) => html`
  <p>Write to ${emailLink(contact)} for anything about holloww.</p>

  <h2>Copyright and takedown</h2>
  <p>holloww does not host manga images. It lists titles from other websites, and the app loads images from those websites. Removing something here does not remove it there.</p>
  <p>If you hold the rights to a work and want it gone from holloww, send:</p>
  <ul>
    <li>the title, and the link to it on the source website</li>
    <li>who you are, and how you are connected to the rights holder</li>
    <li>an address where we can reach you</li>
  </ul>
  <p>We will review the request and remove access to the work when it is justified.</p>

  <h2>Security problems</h2>
  <p>Please report them to the same address before telling others.</p>
`

export const createPagesRoute = (contactEmail: string) => {
  const route = new Hono()
  const headers = secureHeaders({
    contentSecurityPolicy: {
      defaultSrc: ["'none'"],
      styleSrc: ["'unsafe-inline'"],
      baseUri: ["'none'"],
      formAction: ["'none'"],
      frameAncestors: ["'none'"],
    },
  })

  route.get('/privacy', headers, (c) => c.html(page('Privacy', privacy(contactEmail))))
  route.get('/terms', headers, (c) => c.html(page('Terms', terms(contactEmail))))
  route.get('/contact', headers, (c) => c.html(page('Contact and takedown', contactPage(contactEmail))))

  return route
}
