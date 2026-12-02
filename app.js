(() => {
  const KEY = 'minerush-save-v1';
  const tg = window.Telegram?.WebApp;
  const saved = JSON.parse(localStorage.getItem(KEY) || '{}');
  const state = { coins: Number(saved.coins) || 0, total: Number(saved.total) || 0, energy: Number.isFinite(saved.energy) ? saved.energy : 100, power: Number(saved.power) || 1, taps: Number(saved.taps) || 0 };
  const telegramMode = Boolean(tg?.initData);
  const tapApi = 'https://xmdvteszlsoiwrymxkqs.supabase.co/functions/v1/tap';
  const $ = (id) => document.getElementById(id);
  const user = tg?.initDataUnsafe?.user;
  if (tg) { tg.ready(); tg.expand(); }
  $('userPill').textContent = user ? (user.first_name || user.username || 'Telegram miner') : 'Guest miner';
  $('saveNote').textContent = user ? 'Telegram mode active · progress saves on this device for now.' : 'Progress saves automatically on this device.';

  function level() { return Math.floor(state.total / 500) + 1; }
  function nextUpgradeCost() { return 100 * state.power; }
  function save() { localStorage.setItem(KEY, JSON.stringify(state)); }
  function format(n) { return n.toLocaleString('en-US'); }
  function render() {
    const lvl = level();
    $('coins').textContent = format(state.coins);
    $('totalStat').textContent = format(state.total);
    $('powerStat').textContent = state.power;
    $('tapValue').textContent = `+${state.power} per tap`;
    $('levelLabel').textContent = `Level ${lvl} Miner`;
    $('levelProgress').style.width = `${(state.total % 500) / 5}%`;
    $('energy').textContent = Math.floor(state.energy);
    $('energyProgress').style.width = `${state.energy}%`;
    $('streak').textContent = `${state.taps} tap${state.taps === 1 ? '' : 's'}`;
    $('upgradeCost').textContent = format(nextUpgradeCost());
    $('upgradeButton').disabled = telegramMode || state.coins < nextUpgradeCost();
  }
  let toastTimer;
  function toast(message) { const el = $('toast'); el.textContent = message; el.classList.add('show'); clearTimeout(toastTimer); toastTimer = setTimeout(() => el.classList.remove('show'), 1300); }
  $('mineButton').addEventListener('click', async () => {
    if (telegramMode) {
      try {
        const response = await fetch(tapApi, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ initData: tg.initData }) });
        const result = await response.json();
        if (result.points !== undefined) { state.coins = Number(result.points); state.total = Number(result.total_taps); state.energy = Number(result.energy); render(); }
        if (!result.accepted) return toast(result.error ? result.error.replaceAll('_', ' ') : result.reason === 'rate_limited' ? 'Tap a little slower' : result.reason === 'out_of_energy' ? 'Out of energy — recharge soon' : 'Tap rejected');
        state.taps += 1; render();
        return;
      } catch { return toast('Connection problem — try again'); }
    }
    if (state.energy < 1) return toast('Out of energy — recharge soon');
    state.coins += state.power; state.total += state.power; state.taps += 1; state.energy -= 1; save(); render();
    if (state.total % 500 < state.power) toast(`Level ${level()} unlocked!`);
  });
  $('upgradeButton').addEventListener('click', () => {
    const cost = nextUpgradeCost();
    if (state.coins < cost) return;
    state.coins -= cost; state.power += 1; save(); render(); toast(`Pickaxe upgraded to ${state.power} power`);
  });
  setInterval(() => { if (state.energy < 100) { state.energy = Math.min(100, state.energy + 1); save(); render(); } }, 3000);
  render();
})();
