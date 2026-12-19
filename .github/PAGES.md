# GitHub Pages

- `/arena-din-lumea-de-dincolo/`: the original offline-capable HTML game (`index.html` and the adjacent CSS/JS files from `main`, copied unchanged).
- `/arena-din-lumea-de-dincolo/3d/`: the Godot Web Compatibility release, with the official nonthreaded Godot 4.5.1 template. The build downloads no game assets: it exports the checked-in project from the authorized `preview/epic-desktop` branch. See `3d/NOTICE.txt` for redistribution notices and `3d/revision.txt` for the published `main` and 3D commit IDs, in that order.

Pages must use **GitHub Actions** as its source. The workflow runs only on `main` and needs neither repository secrets nor a third-party service. It polls the authorized preview branch every ten minutes (GitHub may delay scheduled runs), or you can run **Publish games to Pages** manually on `main` for an immediate check. Main's 3D source is never used. The workflow rechecks both refs before deployment and will not publish a superseded build. Pull requests do not trigger it. Treat write access to the authorized preview branch as permission to publish its Godot game publicly.

To recover from a bad 3D change, revert it on the authorized preview branch with a normal commit and rerun the workflow. To recover the old HTML-only site, switch **Settings → Pages → Source** back to **Deploy from a branch**, `main`, `/(root)`; wait for its Pages build. This does not modify the offline HTML files or reset browser storage. Switch back to **GitHub Actions** and dispatch manually to restore both editions. Do not force-push either branch.
