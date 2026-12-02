## 2023-10-27 - Client-Side Cloudinary Admin API Secret Exposure
**Vulnerability:** The application was passing the `CLOUDINARY_API_SECRET` directly to the client via `String.fromEnvironment` and using it to authenticate Cloudinary Admin API calls (`_loadEpisodesFromCloudinaryAdmin`) using `Basic $auth`.
**Learning:** Client-side applications (like Flutter apps) cannot securely store secrets. Distributing admin credentials to the client exposes the entire Cloudinary account to compromise.
**Prevention:** Never use or pass admin API secrets on the client side. Video lists or assets should be fetched via unsigned client API keys, a public JSON playlist, or a secure backend proxy.
