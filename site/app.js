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

async function loadCatalog() {
  try {
    const catalog = await (await fetch(`${RAW}/catalog/drivers.json`)).json();
    const tbody = $("driver-table").querySelector("tbody");
    tbody.innerHTML = catalog.drivers
      .map((d) => `<tr><td>${d.brand}</td><td>${d.driver}</td><td>${d.notes}</td></tr>`)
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
    if (!rel.assets) throw new Error(rel.message || "no release");
    const intunewin = rel.assets.find((a) => a.name.endsWith(".intunewin"));
    const exportFile = rel.assets.find((a) => a.name.endsWith(".printerExport"));
    const mb = (n) => (n / 1024 / 1024).toFixed(1) + " MB";
    el.innerHTML = `
      <p><strong>${rel.name}</strong> — built ${new Date(rel.published_at).toLocaleDateString()}</p>
      <ul>
        <li><a href="${intunewin.browser_download_url}" download>⬇ SchoolPrintDrivers.intunewin</a> (${mb(intunewin.size)}) — upload this to Intune</li>
        <li><a href="${exportFile.browser_download_url}" download>⬇ drivers.printerExport</a> (${mb(exportFile.size)}) — current merged driver set</li>
      </ul>`;
  } catch {
    el.innerHTML = `<p class="hint">No package built yet. The first build runs after you upload a driver export or enable the workflow.</p>`;
  }
}

async function upload() {
  const pat = $("pat").value.trim();
  const file = $("file").files[0];
  if (!pat || !file) return setStatus("Enter a token and choose a .printerExport file.", false);
  if (!file.name.toLowerCase().endsWith(".printerexport"))
    return setStatus("File must be a .printerExport created by printbrm.", false);

  $("upload-btn").disabled = true;
  const headers = { Authorization: `Bearer ${pat}` };

  try {
    setStatus("Uploading export to the inbox release…");
    let rel = await (await fetch(`${API}/releases/tags/inbox`, { headers })).json();
    if (!rel.id) {
      rel = await (
        await fetch(`${API}/releases`, {
          method: "POST",
          headers: { ...headers, "Content-Type": "application/json" },
          body: JSON.stringify({ tag_name: "inbox", name: "Driver Export Inbox", draft: false }),
        })
      ).json();
    }

    const old = (rel.assets || []).find((a) => a.name === file.name);
    if (old) {
      await fetch(`${API}/releases/assets/${old.id}`, { method: "DELETE", headers });
    }

    const upUrl = rel.upload_url.replace("{name}", encodeURIComponent(file.name))
      .replace("{label}", "").replace(/\?.*$/, "") + `?name=${encodeURIComponent(file.name)}`;
    await fetch(upUrl, {
      method: "POST",
      headers: { ...headers, "Content-Type": "application/octet-stream" },
      body: file,
    });

    setStatus("Triggering package rebuild…");
    const run = await fetch(`${API}/actions/workflows/build.yml/dispatches`, {
      method: "POST",
      headers: { ...headers, "Content-Type": "application/json" },
      body: JSON.stringify({ ref: "main" }),
    });
    if (!run.ok) throw new Error("Build trigger failed (" + run.status + "). Does the token have Actions:write?");

    setStatus("✅ Uploaded! The package is rebuilding — it appears under 'Latest Intune Package' in a few minutes.");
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
