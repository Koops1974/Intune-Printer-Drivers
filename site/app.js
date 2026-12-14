const OWNER = "Koops1974";
const REPO = "Intune-Printer-Drivers";
const API = `https://api.github.com/repos/${OWNER}/${REPO}`;
const RAW = `https://raw.githubusercontent.com/${OWNER}/${REPO}/main`;

const $ = (id) => document.getElementById(id);
const setStatus = (msg, ok = true) => {
  const el = $("status");
  el.hidden = false;
  el.textContent = msg;
  el.className = "status " + (ok ? "ok" : "err");
};

async function gh(url, opts = {}) {
  const res = await fetch(url, opts);
  let body = null;
  try { body = await res.json(); } catch { }
  if (!res.ok) {
    const msg = (body && body.message) || res.statusText;
    if (res.status === 401) throw new Error("Token rejected (401) - use a classic PAT with 'repo' + 'workflow' scopes");
    if (res.status === 403) throw new Error("Access denied (403) - token lacks permissions or you are rate-limited: " + msg);
    if (res.status === 404) throw new Error("Not found (404) - check the token can see this repo: " + msg);
    throw new Error(msg + " (" + res.status + ")");
  }
  return body;
}

async function loadCatalog() {
  try {
    const catalog = await (await fetch(`${RAW}/catalog/drivers.json`)).json();
    const tbody = $("driver-table").querySelector("tbody");
    tbody.innerHTML = catalog.drivers
      .map((d) => `<tr><td>${d.brand}</td><td>${d.driver}</td><td>${d.notes}</td><td class="${d.included ? 'ok' : 'missing'}">${d.included ? '✔ Yes' : '✘ Missing'}</td></tr>`)
      .join("");
  } catch (e) {
    $("driver-table").style.display = "none";
    setStatus("Could not load driver catalog: " + e.message, false);
  }
}

async function loadRelease() {
  const el = $("release-info");
  try {
    const rel = await (await fetch(`${API}/releases/tags/package-latest`)).json();
    if (!rel.assets || !rel.assets.length) throw new Error(rel.message || "no release");
    const mb = (n) => (n / 1024 / 1024).toFixed(1) + " MB";
    const items = rel.assets
      .map((a) => `<li><a href="${a.browser_download_url}" download>⬇ ${a.name}</a> (${mb(a.size)})${a.name.endsWith(".intunewin") ? " — upload this to Intune" : ""}</li>`)
      .join("");
    el.innerHTML = `
      <p><strong>${rel.name}</strong> — built ${new Date(rel.published_at).toLocaleDateString()}</p>
      <ul>${items}</ul>`;
  } catch {
    el.innerHTML = `<p class="hint">No package built yet. The first build runs after you upload a driver export or enable the workflow.</p>`;
  }
}

async function upload() {
  const pat = $("pat").value.trim();
  const file = $("file").files[0];
  if (!pat || !file) return setStatus("Enter a token and choose a .printerExport file.", false);
  if (!file.name.toLowerCase().endsWith(".printerexport"))
    return setStatus("File must be a .printerExport created by PrintBrm.", false);
  if (file.size > 2 * 1024 ** 3)
    return setStatus("File exceeds the 2 GB GitHub release asset limit.", false);

  $("upload-btn").disabled = true;
  const headers = {
    Authorization: `Bearer ${pat}`,
    Accept: "application/vnd.github+json",
    "X-GitHub-Api-Version": "2022-11-28",
  };
  const jsonHeaders = { ...headers, "Content-Type": "application/json" };

  try {
    setStatus("Checking token access…");
    await gh(API, { headers });

    setStatus("Uploading export to the inbox release…");
    let rel;
    const existing = await fetch(`${API}/releases/tags/inbox`, { headers });
    if (existing.ok) {
      rel = await existing.json();
    } else {
      rel = await gh(`${API}/releases`, {
        method: "POST",
        headers: jsonHeaders,
        body: JSON.stringify({ tag_name: "inbox", name: "Driver Export Inbox", draft: false }),
      });
    }

    const old = (rel.assets || []).find((a) => a.name === file.name);
    if (old) await gh(`${API}/releases/assets/${old.id}`, { method: "DELETE", headers });

    const upUrl = rel.upload_url.replace("{?name,label}", `?name=${encodeURIComponent(file.name)}`);
    const up = await fetch(upUrl, {
      method: "POST",
      headers: { ...headers, "Content-Type": "application/octet-stream" },
      body: file,
    });
    if (!up.ok) throw new Error(`Asset upload failed (${up.status}): ${(await up.text()).slice(0, 200)}`);

    setStatus("Triggering package rebuild…");
    await gh(`${API}/actions/workflows/build.yml/dispatches`, {
      method: "POST",
      headers: jsonHeaders,
      body: JSON.stringify({ ref: "main" }),
    });

    setStatus("✅ Uploaded! Rebuilding now — the new package appears under 'Latest Intune Package' in a few minutes.");
    loadRelease();
  } catch (e) {
    setStatus("❌ " + e.message, false);
  } finally {
    $("upload-btn").disabled = false;
  }
}

$("upload-btn").addEventListener("click", upload);
$("repo-link").href = `https://github.com/${OWNER}/${REPO}`;
loadCatalog();
loadRelease();
