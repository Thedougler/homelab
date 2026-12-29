// Business Text "after render" code of the showcase's header (hero.hbs): every element with `data-sc-age` (a Unix time
// in milliseconds, the newest sample the panel read) shows how old the figures are, counted up each second between
// the dashboard's refreshes. The returned function stops the clock when the panel renders again or closes.
const stamps = Array.from(context.element.querySelectorAll('[data-sc-age]'));
const say = (ms) => {
  const s = Math.max(0, Math.round((Date.now() - ms) / 1000));
  if (s < 90) return `${s} s ago`;
  if (s < 5400) return `${Math.round(s / 60)} min ago`;
  return `${Math.round(s / 3600)} h ago`;
};
const tick = () =>
  stamps.forEach((el) => {
    const ms = Number(el.dataset.scAge);
    el.textContent = ms > 0 ? `Updated ${say(ms)}` : 'Awaiting data';
    el.classList.toggle('sc-stale', ms > 0 && Date.now() - ms > 180000);
  });
tick();
const timer = stamps.length ? setInterval(tick, 1000) : null;
return () => clearInterval(timer);
