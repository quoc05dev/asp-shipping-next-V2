This is a [Next.js](https://nextjs.org) project bootstrapped with [`create-next-app`](https://nextjs.org/docs/app/api-reference/cli/create-next-app).

## Getting Started

First, run the development server:

```bash
npm run dev
# or
yarn dev
# or
pnpm dev
# or
bun dev
```

Open [http://localhost:3000](http://localhost:3000) with your browser to see the result.

You can start editing the page by modifying `app/page.tsx`. The page auto-updates as you edit the file.

This project uses [`next/font`](https://nextjs.org/docs/app/building-your-application/optimizing/fonts) to automatically optimize and load [Geist](https://vercel.com/font), a new font family for Vercel.

## Learn More

To learn more about Next.js, take a look at the following resources:

- [Next.js Documentation](https://nextjs.org/docs) - learn about Next.js features and API.
- [Learn Next.js](https://nextjs.org/learn) - an interactive Next.js tutorial.

You can check out [the Next.js GitHub repository](https://github.com/vercel/next.js) - your feedback and contributions are welcome!

## Database and deployment

Production runs as `Nginx (host) -> Next.js (Docker) -> PostgreSQL (Docker)`.
The Compose stack binds the web container to `127.0.0.1:${WEB_PORT:-3100}`; host Nginx owns `80/443`.
If `3100` is already used on the host, set `WEB_PORT` in `.env` and use the same port in the Nginx `proxy_pass` below.

```bash
cp .env.example .env
# Set POSTGRES_PASSWORD, DATABASE_URL, BETTER_AUTH_SECRET, BETTER_AUTH_URL,
# ADMIN_EMAIL and ADMIN_PASSWORD. Set WEB_PORT only if 3100 is taken.
# DATABASE_URL must use the password from POSTGRES_PASSWORD and host "db".

docker compose --profile tools build
docker compose --profile tools run --rm tools npm run db:migrate
docker compose --profile tools run --rm tools npm run seed
docker compose --profile tools run --rm tools npm run create:admin
docker compose up -d
```

Run `seed` only once on a new database. It overwrites seeded content on later runs.

`CMS_PROVIDER=postgres` is set by Compose. Local `npm run dev` defaults to `CMS_PROVIDER=local` and needs no database.

### Host Nginx

Create `/etc/nginx/sites-available/asp-shipping.conf`, replace the domain, then enable it:

```nginx
server {
    listen 80;
    listen [::]:80;
    server_name asp.example.com;

    client_max_body_size 10m;

    location / {
        proxy_pass http://127.0.0.1:3100;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

```bash
ln -s /etc/nginx/sites-available/asp-shipping.conf /etc/nginx/sites-enabled/
nginx -t
systemctl reload nginx
certbot --nginx -d asp.example.com
```

### Automatic database backups

Install a daily cron job on the VPS (after the project and `.env` are in place):

```bash
bash scripts/install-backup-cron.sh
```

It runs at 02:00 VPS local time, writes dumps to `backups/`, logs to
`backups/backup.log`, and retains the latest 7 days. The installer is safe to
run again; it replaces only this project's cron entry. Verify it with:

```bash
crontab -l
bash scripts/backup-db.sh # optional immediate test
```

The backup remains on the VPS; configure off-site sync with `rclone` or `restic`
for protection against VPS or disk failure.

