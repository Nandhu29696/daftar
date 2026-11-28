# Put the judge web link live on the VPS (D-049)

The VPS serves the API with nginx (`api.daftar.sugas-aitech.in` → the `daftar-api` container on
port 8015). The web app is a folder of static files served by the same nginx at
`https://app.daftar.sugas-aitech.in`. About 15 minutes, once.

## 1. DNS (your DNS provider)

Add an **A record**: `app.daftar.sugas-aitech.in` → `187.127.166.46` (the same address as
`api.daftar.sugas-aitech.in`). Check it from the PC: `nslookup app.daftar.sugas-aitech.in`.

## 2. nginx site (on the server)

Copy `deploy/nginx/app.daftar.sugas-aitech.in.conf` to the server, then:

```bash
sudo mkdir -p /var/www/daftar-web
sudo cp app.daftar.sugas-aitech.in.conf /etc/nginx/sites-available/
sudo ln -s /etc/nginx/sites-available/app.daftar.sugas-aitech.in.conf /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
```

## 3. HTTPS (on the server, after DNS answers)

```bash
sudo certbot --nginx -d app.daftar.sugas-aitech.in
```

(The API's certificate came the same way; if `certbot` isn't installed:
`sudo apt install certbot python3-certbot-nginx`.)

## 4. Let the web app call the API (on the server)

Browsers only let `app.daftar…` call `api.daftar…` if the API says so. In
`/var/www/daftar-api/secrets/api.env` add (or extend, comma-separated):

```
CORS_ORIGINS=https://app.daftar.sugas-aitech.in
```

then `docker compose -f docker-compose.prod.yml up -d --force-recreate api`.

## 5. Upload the build (from the PC, app repo root, Git Bash)

```bash
REMOTE_DIR=/var/www/daftar-web bash scripts/deploy-web.sh root@187.127.166.46
```

It builds with `env/uat.json`, uploads, swaps the folder in one step, and checks the site and
`/privacy.html` answer. Re-run it after any app change; no nginx reload needed.

## 6. Check

- `https://app.daftar.sugas-aitech.in` loads the sign-in screen.
- Sign in as the judge and follow `docs/JUDGES.md` in a private window.
- `https://app.daftar.sugas-aitech.in/samples/sample-visa-aisha.jpg` downloads the SAMPLE photo.
