# MineRush Supabase backend

## 1. Create the database schema

Open the Supabase SQL Editor and run `schema.sql` once.

## 2. Deploy the tap function

Install the Supabase CLI, log in, link the project, then deploy:

```bash
supabase login
supabase link --project-ref xmdvteszlsoiwrymxkqs
supabase functions deploy tap --no-verify-jwt
supabase secrets set TELEGRAM_BOT_TOKEN="YOUR_BOT_TOKEN"
```

Never commit the bot token or a service-role key. Set secrets through Supabase or the hosting provider's secret manager.

The function verifies Telegram Web App `initData`, applies server-side rate limits and energy, and records accepted/rejected taps. It does not mint or distribute MRUSH. Token rewards remain disabled until the snapshot rules and token launch are approved.
