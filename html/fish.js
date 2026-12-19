'use strict';
// Line-art fish icons, one per `shape` in fish.lua. 120x48 viewBox, stroke = currentColor.
const FISH_SHAPES = {
  classic: '<path d="M8 24c14-14 46-18 72-9 9 3 16 6 21 9-5 3-12 6-21 9-26 9-58 5-72-9z"/><path d="M101 24l15-11-4 11 4 11z"/><path d="M48 15c5-6 14-8 22-7"/><path d="M52 33c4 5 10 7 17 6"/><circle cx="22" cy="21.5" r="1.6" fill="currentColor"/><path d="M33 17c3 4 3 10 0 14" opacity=".5"/>',
  long: '<path d="M6 24c18-9 56-12 84-6 6 1 10 3 13 6-3 3-7 5-13 6-28 6-66 3-84-6z"/><path d="M103 24l13-8-3 8 3 8z"/><path d="M50 18c6-5 16-6 24-5"/><path d="M58 30l6 6"/><circle cx="18" cy="22.5" r="1.4" fill="currentColor"/>',
  flat: '<path d="M14 24c10-13 40-19 62-15 12 2 20 8 24 15-4 7-12 13-24 15-22 4-52-2-62-15z"/><path d="M100 24l14-8v16z"/><path d="M28 14c16-6 44-8 62 0" opacity=".5"/><path d="M28 34c16 6 44 8 62 0" opacity=".5"/><circle cx="26" cy="19" r="1.5" fill="currentColor"/><circle cx="31" cy="17" r="1.5" fill="currentColor"/>',
  round: '<path d="M22 24c6-15 26-20 44-17 14 2 24 9 28 17-4 8-14 15-28 17-18 3-38-2-44-17z"/><path d="M94 24l16-10-4 10 4 10z"/><path d="M42 9c6-5 18-6 28-2"/><path d="M44 39c6 5 16 6 24 3"/><circle cx="33" cy="21" r="1.7" fill="currentColor"/><path d="M46 14c4 6 4 14 0 20" opacity=".5"/>',
  eel: '<path d="M6 25c8-6 16-6 24-1s18 6 28 0 20-7 30-1 16 5 26 0"/><path d="M6 25c8 4 16 4 24 1s18-4 28 2 20 6 30 0 16-4 26 0"/><circle cx="11" cy="24" r="1.3" fill="currentColor"/>',
  shark: '<path d="M8 22c-2-6 2-8 6-7 12-3 40-6 66-2 10 2 18 6 22 11-4 4-12 7-22 8-26 3-54 1-66-2-4 1-8-1-6-8z"/><path d="M102 24l14-14-3 14 3 12z"/><path d="M52 13l8-11 6 12"/><path d="M58 33l-4 9 10-7"/><path d="M14 15v14" /><circle cx="12" cy="16" r="1.4" fill="currentColor"/><path d="M26 19v8M30 19v8M34 19v8" opacity=".5"/>',
  tuna: '<path d="M10 24c12-12 40-17 64-12 12 2 20 7 26 12-6 5-14 10-26 12-24 5-52 0-64-12z"/><path d="M100 24l16-16-6 16 6 16z"/><path d="M46 13l10-8 6 9"/><path d="M50 35l8 6 4-7"/><path d="M80 15l2-3M86 16l2-3M80 33l2 3M86 32l2 3" opacity=".6"/><circle cx="22" cy="22" r="1.8" fill="currentColor"/>',
  sword: '<path d="M2 23l26-1"/><path d="M28 22c12-8 34-11 52-7 8 2 14 5 18 9-4 4-10 7-18 9-18 4-40 1-52-7z"/><path d="M98 24l16-15-5 15 5 15z"/><path d="M48 15l8-12 8 12"/><circle cx="34" cy="21.5" r="1.4" fill="currentColor"/>',
  cat: '<path d="M10 26c4-8 18-12 36-12 22 0 42 3 56 10-14 7-34 10-56 10-18 0-32-2-36-8z"/><path d="M102 24l14-8-3 8 3 8z"/><path d="M50 14c4-5 10-6 16-5"/><path d="M12 25c-4 2-7 6-8 10M12 27c-3 4-4 8-4 12M14 22c-4-1-8 0-10 2" opacity=".7"/><circle cx="20" cy="21" r="1.4" fill="currentColor"/>',
  gar: '<path d="M2 24l20-3 2 6z"/><path d="M22 21c14-5 40-7 64-4 8 1 14 4 18 7-4 3-10 6-18 7-24 3-50 1-64-4z"/><path d="M104 24l12-8-3 8 3 8z"/><path d="M76 17l6-6 4 7M76 31l6 6 4-7"/><circle cx="26" cy="22" r="1.4" fill="currentColor"/><path d="M40 20h30M40 28h30" opacity=".35"/>',
};

function fishSvg(shape, w = 120, h = 48) {
  const body = FISH_SHAPES[shape] || FISH_SHAPES.classic;
  return `<svg width="${w}" height="${h}" viewBox="0 0 120 48" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${body}</svg>`;
}

// Shop items, 48x48 viewBox.
const ROD = (n) => `<path d="M8 42L40 6"/><path d="M40 6c4 10 4 20-2 28"/><path d="M38 34v4"/><circle cx="14" cy="34" r="3.5"/>${n > 1 ? '<path d="M18 29l3-3"/>' : ''}${n > 2 ? '<path d="M22 24l3-3M26 19l3-3"/>' : ''}`;
const ITEM_ART = {
  fishing_rod_basic: ROD(1),
  fishing_rod_carbon: ROD(2),
  fishing_rod_pro: ROD(3),
  fishing_bait_worm: '<path d="M8 30c4-8 10-8 14 0s10 8 14 0 6-8 6-8"/><circle cx="41" cy="21" r=".8" fill="currentColor"/>',
  fishing_bait_shrimp: '<path d="M34 12c-12-2-22 6-22 16 0 6 4 10 9 10"/><path d="M21 38l-6 4M21 38l-2 6"/><path d="M34 12c4 1 6 4 6 8-8 0-12 4-14 10"/><path d="M38 10l6-4M37 9l3-6"/><path d="M22 20l4 4M18 26l5 3"/>',
  fishing_bait_lure: '<path d="M10 24c6-8 18-10 26-4-8 8-20 10-26 4z"/><path d="M36 20l6-4M36 22l6 3"/><circle cx="16" cy="22" r="1.5" fill="currentColor"/><path d="M22 30v6c0 3-4 3-4 0"/><path d="M4 22h6"/>',
};

function itemSvg(item, size = 72) {
  return `<svg width="${size}" height="${size}" viewBox="0 0 48 48" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ITEM_ART[item] || ''}</svg>`;
}
