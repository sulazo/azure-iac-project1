$ErrorActionPreference = 'Stop'

$siteRoot = Join-Path $env:SystemDrive 'inetpub\wwwroot'
if (-not (Test-Path -LiteralPath $siteRoot -PathType Container)) {
    throw "IIS default site directory was not found at $siteRoot. Check the IIS site's physical path."
}
$inventoryRoot = Join-Path $siteRoot 'inventory'

$page = @'
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Inventory Lab</title>
<style>
  :root { color-scheme: light; font-family: system-ui, sans-serif; color: #142c28; background: #eef3f0; }
  * { box-sizing: border-box; }
  body { margin: 0; }
  header { background: #143b32; color: #fff; padding: 2.75rem 1.25rem 3.75rem; }
  header div, main { max-width: 62rem; margin: auto; }
  h1 { margin: 0; font-size: clamp(2rem, 6vw, 3.5rem); letter-spacing: -.05em; }
  header p { color: #d0e4da; margin-bottom: 0; }
  main { padding: 0 1.25rem 2rem; margin-top: -1.5rem; }
  section { background: #fff; border: 1px solid #d9e4dd; border-radius: 1rem; padding: 1.25rem; margin-bottom: 1rem; }
  h2 { margin: 0 0 1rem; font-size: 1.15rem; }
  form { display: grid; grid-template-columns: 1fr 1.65fr .7fr auto; gap: .8rem; align-items: end; }
  label { display: grid; gap: .35rem; font-weight: 650; font-size: .85rem; min-width: 0; }
  input, button { font: inherit; padding: .55rem .7rem; min-height: 2.5rem; border-radius: .4rem; }
  input { border: 1px solid #98aca2; min-width: 0; width: 100%; }
  button { color: white; background: #1b6550; border: 1px solid #1b6550; cursor: pointer; }
  button.remove { background: #fff; color: #344a42; border: 1px solid #98aca2; min-height: 2rem; padding: .25rem .55rem; }
  :focus-visible { outline: 3px solid #1379a1; outline-offset: 2px; }
  #notice { color: #455951; margin: .85rem 0 0; font-size: .9rem; }
  .table-frame { overflow-x: auto; }
  table { width: 100%; border-collapse: collapse; font-size: .95rem; }
  caption { text-align: left; color: #455951; padding-bottom: .65rem; }
  th, td { padding: .6rem .55rem; border-bottom: 1px solid #dee8e2; text-align: left; }
  th { background: #f0f5f2; }
  td:first-child { font-family: ui-monospace, monospace; }
  td:last-child { text-align: right; }
  .quantity { text-align: right; }
  @media (max-width: 40rem) {
    form { grid-template-columns: 1fr 1fr; }
  }
  .credit { margin: .25rem 0 0; color: #455951; font-size: .85rem; }
</style>
</head>
<body>
<header><div><h1>Inventory Lab</h1><p>Manage stock for your Azure IIS lab. Changes are saved in this browser.</p></div></header>
<main>
<section aria-labelledby="add-heading">
<h2 id="add-heading">Add an item</h2>
<form id="item-form">
  <label for="sku">SKU<input id="sku" name="sku" required maxlength="24" pattern="[A-Za-z0-9\-]+" title="Use letters, numbers or hyphens."></label>
  <label for="item-name">Item name<input id="item-name" name="name" required maxlength="60"></label>
  <label for="quantity">Quantity<input id="quantity" name="quantity" type="number" min="0" max="999999" step="1" value="1" required></label>
  <button type="submit">Add item</button>
</form>
<p id="notice" role="status"></p>
</section>
<section aria-labelledby="stock-heading">
<h2 id="stock-heading">Stock on hand</h2>
<div class="table-frame">
<table>
<caption id="count"></caption>
<thead><tr><th scope="col">SKU</th><th scope="col">Item</th><th scope="col" class="quantity">Quantity</th><th scope="col">Action</th></tr></thead>
<tbody id="items"></tbody>
</table>
</div>
</section>
<footer class="credit">Built by Shola Shokunbi</footer>
</main>
<script>
  const storageKey = 'azure-inventory-lab-v1';
  const demoItems = [
    {sku: 'NET-001', name: 'Ethernet cable', quantity: 18},
    {sku: 'PWR-002', name: 'Power adapter', quantity: 7},
    {sku: 'USB-003', name: 'USB-C dock', quantity: 4}
  ];
  const form = document.querySelector('#item-form');
  const tbody = document.querySelector('#items');
  const count = document.querySelector('#count');
  const notice = document.querySelector('#notice');
  let items = demoItems.slice();

  try {
    const saved = JSON.parse(localStorage.getItem(storageKey));
    if (Array.isArray(saved)) items = saved;
  } catch {
    notice.textContent = 'Browser storage could not be loaded.';
  }

  function render() {
    count.textContent = items.length + ' stock records';
    tbody.replaceChildren();
    for (const item of items) {
      const row = tbody.insertRow();
      row.insertCell().textContent = item.sku;
      row.insertCell().textContent = item.name;
      const quantityCell = row.insertCell();
      quantityCell.textContent = item.quantity;
      quantityCell.className = 'quantity';
      const button = document.createElement('button');
      button.className = 'remove';
      button.type = 'button';
      button.textContent = 'Remove';
      button.setAttribute('aria-label', 'Remove ' + item.sku);
      button.addEventListener('click', () => {
        items = items.filter(record => record.sku !== item.sku);
        saveAndRender(item.sku + ' removed.');
        form.elements.sku.focus();
      });
      row.insertCell().append(button);
    }
  }

  function saveAndRender(message) {
    notice.textContent = message;
    try {
      localStorage.setItem(storageKey, JSON.stringify(items));
    } catch {
      notice.textContent += ' Changes could not be saved in this browser.';
    }
    render();
  }

  form.addEventListener('submit', event => {
    event.preventDefault();
    const sku = form.elements.sku.value.toUpperCase();
    const name = form.elements.name.value.trim();
    const quantity = form.elements.quantity.valueAsNumber;

    if (name === '') {
      notice.textContent = 'Enter an item name.';
      form.elements.name.focus();
      return;
    }
    if (items.some(item => item.sku === sku)) {
      notice.textContent = 'That SKU already exists.';
      form.elements.sku.focus();
      return;
    }
    items.push({sku, name, quantity});
    saveAndRender(sku + ' added.');
    form.reset();
    form.elements.sku.focus();
  });

  render();
</script>
</body>
</html>
'@

New-Item -ItemType Directory -Path $inventoryRoot -Force | Out-Null
Set-Content -LiteralPath (Join-Path $inventoryRoot 'index.html') -Value $page -Encoding UTF8
Set-Content -LiteralPath (Join-Path $inventoryRoot 'health.txt') -Value 'ok' -Encoding ASCII

$appUrl = 'http://localhost/inventory/index.html'
$healthUrl = 'http://localhost/inventory/health.txt'
$app = Invoke-WebRequest -Uri $appUrl -UseBasicParsing -TimeoutSec 15
$health = Invoke-WebRequest -Uri $healthUrl -UseBasicParsing -TimeoutSec 15

if ($app.StatusCode -ne 200 -or $app.Content -notmatch '<title>Inventory Lab</title>') {
    throw "Inventory page validation failed at $appUrl."
}
if ($health.StatusCode -ne 200 -or $health.Content.Trim() -ne 'ok') {
    throw "Health file validation failed at $healthUrl."
}

Write-Output "PASS: HTTP 200 at $appUrl"
Write-Output "PASS: HTTP 200 at $healthUrl"
