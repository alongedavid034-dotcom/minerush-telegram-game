# MineRush

A static Telegram-ready tap-to-earn mining game prototype.

## Included

- Tap button that awards coins/points
- Energy system that recharges over time
- Pickaxe upgrades
- Miner levels and progress bar
- Telegram Web App SDK detection and greeting
- Responsive mobile-first UI
- LocalStorage save for the current device

## Backend preparation

The `supabase/` folder contains the server-side schema and Telegram-verified tap function. Run the SQL schema and deploy the Edge Function before counting points toward any MRUSH reward snapshot.

## Run locally

Open `index.html` in a browser, or serve the folder with any static server.

## Telegram setup later

Deploy this folder to Vercel or Netlify. The deployed HTTPS URL can then be added in BotFather for `@Cjmoney_bot` as a Web App/menu button URL.

The current version saves progress locally. A later backend phase can save balances to Telegram user IDs across devices. Do not put a Telegram bot token in this frontend folder.
