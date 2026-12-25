# 🐈‍⬛ BioForge — Free Link in Bio for Everyone

**Official site: https://getbioforge.netlify.app**

BioForge is an original, open-source link-in-bio platform. Claim a unique
username, build a beautiful profile page with themes, music, effects and
social logos — **every feature is free for everyone**. No premium tier, no
paywalls.

> One link for everything you are. Free forever.

Example profile: `https://getbioforge.netlify.app/yourname`

## ✨ Features

- **Unique username claim** — usernames are globally unique and locked to
  your email account. Reserved names (`admin`, `official`, `support`, …)
  can never be claimed, so nobody can impersonate staff.
- **Email signup & login** — your username stays yours; sign back in any
  time to recover your account and page.
- **Fullscreen profile pages** — visitors see only your template:
  your background, your theme, your links. No site chrome.
- **Photo / GIF / video backgrounds** — upload your own media or paste a
  link; avatar, banner, background and music uploads included.
- **Themes, fonts, accent colors, layouts, glass blur** and particle
  effects (sparkles, snow, rain).
- **Music player** on your profile.
- **31 social & payment logos** — Instagram, TikTok, YouTube, Snapchat,
  Discord, X, Facebook, WhatsApp, Telegram, GitHub, Spotify, Twitch,
  LinkedIn, Steam and more. Paste a link and the platform is auto-detected;
  tapping the logo opens that profile.
- **Link cards** with titles, plus tap-to-copy crypto/payment cards.
- **View counter & click analytics** per profile.
- **Aliases** — extra usernames that redirect to your profile.
- **Report / safety flow** for abusive profiles.
- **Multi-language UI** — English, Urdu, Roman Urdu, Hindi, Arabic
  (RTL), Spanish and more in the preview; language switches instantly.
- **Black cat logo** 🐈‍⬛ — BioForge's mascot.

## 🧱 Tech stack

| Layer | Service | Notes |
|---|---|---|
| Frontend | Static HTML/CSS/JS (`site/index.html`) | Single file, no build step |
| Hosting | [Netlify](https://www.netlify.com) (free) | `_redirects` gives `/username` profile routes |
| Database + Auth + Storage | [Supabase](https://supabase.com) (free tier) | Postgres, Row Level Security, email/password auth, storage buckets |
| Email (roadmap) | [Resend](https://resend.com) free SMTP | Activates with a custom domain — see Roadmap |

## 🚀 Run your own BioForge

### 1. Create a Supabase project
Create a free project at [supabase.com](https://supabase.com), then in
**SQL Editor** run, in order:

1. [`supabase/schema.sql`](supabase/schema.sql) — tables (`profiles`,
   `aliases`, `events`, `reports`, `reserved_usernames`), username guard
   triggers, RLS policies, storage buckets with upload limits
   (avatar 2 MB, background/host 10 MB, music 8 MB).
2. [`supabase/grants.sql`](supabase/grants.sql) — table grants for the
   `anon` / `authenticated` API roles (RLS still restricts rows).

### 2. Auth settings
In **Authentication → Sign In / Providers**: enable Email provider.
Phase 1 (no custom domain): turn **Confirm email OFF** — without a
verified domain, verification/recovery mail can't be delivered to the
public for free. Usernames are still locked to the signup email.
In **Authentication → URL Configuration**: set Site URL to your site URL
and add `https://your-site/**` as a redirect URL.

### 3. Configure the frontend
In `site/index.html`, set your Supabase project URL and **publishable
(anon) key**. The publishable key is safe to ship in frontend code — Row
Level Security protects the data. **Never** put the `service_role` /
secret key in frontend code or in this repo.

### 4. Deploy
Drag the `site/` folder (or a zip of it) into Netlify
(**Add new site → Deploy manually**), or deploy to any static host that
supports SPA-style redirects (`/* /index.html 200`, see `site/_redirects`).

## 📁 Repository layout

```
site/            Launch website (index.html, _redirects, netlify.toml)
supabase/        schema.sql + grants.sql (run in Supabase SQL Editor)
docs/            Screenshots & notes
README.md        This file
LICENSE          MIT
```

## 🖼️ Screenshots

Live site: https://getbioforge.netlify.app · Example profile:
https://getbioforge.netlify.app/testing

### Homepage
![BioForge homepage](docs/screenshots/home.png)

### Public profile (fullscreen template)
![BioForge public profile](docs/screenshots/profile.png)

### Log in
![BioForge log in](docs/screenshots/login.png)

### Mobile
| Mobile homepage | Mobile profile |
|---|---|
| ![BioForge mobile homepage](docs/screenshots/mobile-home.png) | ![BioForge mobile profile](docs/screenshots/mobile-profile.png) |

## 🗺️ Roadmap

- [ ] Custom domain (e.g. `bioforge.online`) → shorter profile links
- [ ] Resend SMTP + email confirmation & password recovery mail ON
      (free: 3,000 emails/month)
- [ ] Image/video host UI, widgets (YouTube/Spotify/Discord…),
      leaderboard — already designed in the private preview
- [ ] All 16 languages in the launch build
- [ ] Custom CSS, QR codes, verified/custom badges (free, as always)

## 🔒 Security notes

- Row Level Security: public profiles are readable by anyone; only the
  owner can write their profile/aliases; reports are write-only via API.
- Username immutability and reserved-name blocking are enforced in the
  database with triggers, not just in the UI.
- Uploads are limited by bucket file-size and MIME-type rules, and each
  user can only write inside their own storage folder.

## 📄 License

[MIT](LICENSE) — original code. BioForge is an independent project and is
not affiliated with any other link-in-bio service. All branding and assets
in this repo are original.

## 👤 Author

Built by **Sohaib Abbas Khan** ([@onlyDarweesh](https://github.com/onlyDarweesh))
— Instagram [@itsrealsak](https://www.instagram.com/itsrealsak) ·
TikTok [@xsohaib_](https://www.tiktok.com/@xsohaib_)

**Claim your username free: https://getbioforge.netlify.app** 🐈‍⬛
