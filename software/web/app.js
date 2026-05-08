const LIVE_DATA_URL = "./data/live_dashboard.json";
const FALLBACK_DATA_URL = "./data/live_dashboard.example.json";
const REFRESH_MS = 60_000;

let map;
let markersLayer;

async function loadDashboardData() {
  const liveUrl = `${LIVE_DATA_URL}?ts=${Date.now()}`;

  try {
    const response = await fetch(liveUrl, { cache: "no-store" });
    if (!response.ok) {
      throw new Error(`HTTP ${response.status}`);
    }
    return await response.json();
  } catch (error) {
    const fallbackResponse = await fetch(FALLBACK_DATA_URL, { cache: "no-store" });
    return await fallbackResponse.json();
  }
}

function initializeMap() {
  map = L.map("map", {
    zoomControl: true,
    attributionControl: true
  }).setView([35.6762, 139.6503], 11);

  L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
    maxZoom: 19,
    attribution: "&copy; OpenStreetMap contributors"
  }).addTo(map);

  markersLayer = L.layerGroup().addTo(map);
}

function renderMetrics(data) {
  const metrics = [
    ["Latest CO2", formatPpm(data.summary?.latestPpm)],
    ["Rolling Mean", formatPpm(data.summary?.rollingMeanPpm)],
    ["Reduction Gap", formatPpm(data.summary?.averageReductionPotentialPpm)],
    ["Samples", formatInteger(data.status?.sampleCount)]
  ];

  const metricGrid = document.getElementById("metric-grid");
  metricGrid.innerHTML = metrics.map(([label, value]) => `
    <article class="metric-card">
      <h3>${escapeHtml(label)}</h3>
      <p>${escapeHtml(value)}</p>
    </article>
  `).join("");

  document.getElementById("updated-at").textContent = data.generatedAt ? `Updated ${data.generatedAt}` : "Updated --";
}

function renderStatus(data) {
  const liveAge = data.status?.liveSampleAgeSec;
  const statusText = document.getElementById("status-text");
  const statusDot = document.getElementById("status-dot");

  if (typeof liveAge === "number" && liveAge <= 180) {
    statusDot.className = "status-dot live";
    statusText.textContent = `Live (${Math.round(liveAge)} sec ago)`;
  } else if (data.status?.hasLiveData) {
    statusDot.className = "status-dot stale";
    statusText.textContent = "Data is stale";
  } else {
    statusDot.className = "status-dot";
    statusText.textContent = "Waiting for data";
  }
}

function renderInsights(data) {
  const insightList = document.getElementById("insight-list");
  const insights = Array.isArray(data.insights) && data.insights.length > 0
    ? data.insights
    : ["まだ分析メッセージがありません。MATLAB のライブ収集を開始してください。"];

  insightList.innerHTML = insights.map((insight) => `<li>${escapeHtml(insight)}</li>`).join("");
}

function renderRecentSamples(data) {
  const recentSamplesBody = document.getElementById("recent-samples");
  const allSamples = Array.isArray(data.map?.samples) ? data.map.samples : [];
  const samples = allSamples.slice(-8).reverse();

  if (samples.length === 0) {
    recentSamplesBody.innerHTML = `
      <tr>
        <td colspan="4">まだサンプルがありません</td>
      </tr>
    `;
    return;
  }

  recentSamplesBody.innerHTML = samples.map((sample) => {
    const classification = String(sample.classification ?? "");
    const safeClassification = /^[a-zA-Z0-9_-]+$/.test(classification) ? classification : "";
    return `
    <tr>
      <td>${escapeHtml(sample.timestamp ?? "--")}</td>
      <td>${escapeHtml(formatPpm(sample.co2ppm))}</td>
      <td><span class="badge ${safeClassification}">${escapeHtml(classification)}</span></td>
      <td>${escapeHtml(formatPpm(sample.excessOverSuburbanPpm))}</td>
    </tr>
  `;
  }).join("");
}

function renderMap(data) {
  const samples = Array.isArray(data.map?.samples) ? data.map.samples : [];
  markersLayer.clearLayers();

  if (samples.length === 0) {
    const [lat, lon] = Array.isArray(data.map?.center) ? data.map.center : [35.6762, 139.6503];
    map.setView([lat, lon], data.map?.zoom ?? 11);
    return;
  }

  const bounds = [];
  samples.forEach((sample) => {
    const color = markerColor(sample.classification);
    const marker = L.circleMarker([sample.latitude, sample.longitude], {
      radius: markerRadius(sample.co2ppm),
      color,
      weight: 2,
      fillColor: color,
      fillOpacity: 0.55
    });

    marker.bindPopup(`
      <strong>${escapeHtml(formatPpm(sample.co2ppm))}</strong><br>
      ${escapeHtml(sample.timestamp ?? "--")}<br>
      分類: ${escapeHtml(sample.classification)}<br>
      郊外目標との差: ${escapeHtml(formatPpm(sample.excessOverSuburbanPpm))}
    `);

    marker.addTo(markersLayer);
    bounds.push([sample.latitude, sample.longitude]);
  });

  map.fitBounds(bounds, { padding: [30, 30], maxZoom: 15 });
}

function markerColor(classification) {
  switch (classification) {
    case "hotspot":
      return "#c2410c";
    case "elevated":
      return "#d97706";
    default:
      return "#2563eb";
  }
}

function markerRadius(co2ppm) {
  if (typeof co2ppm !== "number") {
    return 8;
  }
  return Math.max(7, Math.min(18, 6 + (co2ppm - 400) / 55));
}

function formatPpm(value) {
  if (typeof value !== "number" || Number.isNaN(value)) {
    return "--";
  }
  return `${value.toFixed(1)} ppm`;
}

function formatInteger(value) {
  if (typeof value !== "number" || Number.isNaN(value)) {
    return "--";
  }
  return `${Math.round(value)}`;
}

function escapeHtml(value) {
  if (value === null || value === undefined) {
    return "";
  }
  return String(value)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

async function refreshDashboard() {
  const data = await loadDashboardData();
  renderStatus(data);
  renderMetrics(data);
  renderInsights(data);
  renderRecentSamples(data);
  renderMap(data);
}

async function main() {
  initializeMap();
  await refreshDashboard();
  window.setInterval(refreshDashboard, REFRESH_MS);
}

main();
