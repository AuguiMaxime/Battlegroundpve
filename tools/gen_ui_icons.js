// Dessine les icônes du jeu en SVG : contour sombre épais, dégradé, reflet.
//   node tools/gen_ui_icons.js
// Godot les importe ensuite comme des images (assets/ui/icons).
const fs = require('fs'), path = require('path');
const OUT = path.join(__dirname, '..', 'assets', 'ui', 'icons');
const INK = '#2a1206';
const icons = {};
let defs, n;

/** Dégradé vertical, du clair au foncé. */
function grad(...stops) {
  const id = 'g' + n++;
  defs.push(`<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1">` +
    stops.map((c, i) => `<stop offset="${i / (stops.length - 1)}" stop-color="${c}"/>`).join('') + '</linearGradient>');
  return `url(#${id})`;
}
/** Forme pleine avec son contour. */
const shape = (d, fill, w = 9) => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round"/>`;
const flat = (d, fill, o = 1) => `<path d="${d}" fill="${fill}" fill-opacity="${o}"/>`;
const line = (d, c, w, o = 1) => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-opacity="${o}" stroke-linecap="round" stroke-linejoin="round"/>`;
/** Trait épais : contour, couleur, puis reflet. */
const tube = (d, c, w, shine = '#ffffff') => line(d, INK, w + 12) + line(d, c, w) + (shine ? line(d, shine, w * 0.28, 0.45) : '');
const circle = (x, y, r, fill, w = 9) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}"` + (w ? ` stroke="${INK}" stroke-width="${w}"` : '') + '/>';
const ell = (x, y, rx, ry, fill, o = 1, rot = 0) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${fill}" fill-opacity="${o}" transform="rotate(${rot} ${x} ${y})"/>`;
const group = (t, s) => `<g transform="${t}">${s}</g>`;
const P = (r, a, x = 64, y = 64) => [x + r * Math.cos(a), y + r * Math.sin(a)].map(v => v.toFixed(1)).join(' ');

function icon(name, draw) {
  defs = [];
  n = 0;
  const body = draw();
  icons[name] = `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs>${defs.join('')}</defs>${body}</svg>\n`;
}

const GOLD = () => grad('#fff3a0', '#ffc730', '#d97a0a');
const CREAM = () => grad('#ffffff', '#ffe9b8', '#f0b65a');
const STEEL = () => grad('#ffffff', '#c3d0de', '#74859a');
const RED = () => grad('#ff8f70', '#e8302a', '#96101c');
const WOOD = () => grad('#c98544', '#7a421a');

// Étoile à facettes : chaque branche a un côté clair et un côté sombre.
function star(x, y, R, r, w) {
  const at = (i) => P(i % 2 ? r : R, -Math.PI / 2 + i * Math.PI / 5, x, y);
  let d = 'M' + at(0);
  for (let i = 1; i < 10; i++) d += ' L' + at(i);
  let s = shape(d + 'Z', GOLD(), w);
  // Facettes à l'intérieur du contour.
  const k = 1 - w * 0.95 / R;
  const f = (i) => P((i % 2 ? r : R) * k, -Math.PI / 2 + i * Math.PI / 5, x, y);
  for (let i = 0; i < 10; i += 2) {
    s += flat(`M${x} ${y} L${f(i)} L${f(i + 1)}Z`, '#c86400', 0.55);
    s += flat(`M${x} ${y} L${f(i)} L${f((i + 9) % 10)}Z`, '#fffbe0', 0.55);
  }
  return s;
}
icon('star', () => star(64, 68, 56, 27, 11) + ell(64, 34, 4, 10, '#ffffff', 0.9));
icon('coin', () => circle(64, 64, 52, GOLD(), 9) + circle(64, 64, 38, grad('#e08a10', '#ffcf3f'), 0) +
  star(64, 66, 27, 13, 0) + line('M28 46 A40 40 0 0 1 52 26', '#ffffff', 7, 0.85));
icon('heart', () => shape('M64 114 C18 82 8 60 12 42 C17 16 48 12 64 36 C80 12 111 16 116 42 C120 60 110 82 64 114Z', RED(), 10) +
  ell(36, 42, 9, 15, '#ffffff', 0.75, 35) + flat('M64 106 C92 84 108 66 108 46 C104 72 84 88 64 106Z', '#5a0010', 0.35));
icon('bolt', () => shape('M76 6 L22 72 L56 72 L44 122 L106 50 L72 50Z', grad('#fffbc0', '#ffd21f', '#ff7a00'), 10) +
  flat('M70 22 L36 66 L48 66Z', '#ffffff', 0.75));
icon('snow', () => {
  let arms = '';
  for (let i = 0; i < 6; i++) {
    const a = i * Math.PI / 3 - Math.PI / 2;
    arms += `M64 64 L${P(50, a)} M${P(32, a)} L${P(48, a + 0.42)} M${P(32, a)} L${P(48, a - 0.42)} `;
  }
  return line(arms, '#0c3360', 21) + line(arms, '#9fe0ff', 11) + line(arms, '#ffffff', 5) + circle(64, 64, 9, '#ffffff', 0);
});
// Flèches qui tournent
const turn = (c, w = 17) => shape('M114 8 L116 60 L66 46Z', c, 9) +
  line('M96 38 A40 40 0 1 0 104 74', INK, w + 13) + line('M96 38 A40 40 0 1 0 104 74', c, w) + flat('M109 18 L111 53 L78 44Z', c);
icon('refresh', () => turn('#ffe39a') + line('M86 31 A40 40 0 0 0 25 58', '#ffffff', 5, 0.8));
icon('replay', () => group('translate(128 0) scale(-1 1)', turn('#ffe39a') + line('M86 31 A40 40 0 0 0 25 58', '#ffffff', 5, 0.8)));
icon('cycle', () => {
  const half = (c) => line('M22 58 A43 43 0 0 1 88 30', INK, 27) + shape('M82 6 L112 44 L68 52Z', c, 9) +
    line('M22 58 A43 43 0 0 1 88 30', c, 15) + line('M26 50 A43 43 0 0 1 60 24', '#ffffff', 4, 0.7);
  return half('#74e86a') + group('rotate(180 64 64)', half('#2fb54a'));
});
icon('up', () => shape('M64 8 L116 64 L86 64 L86 118 L42 118 L42 64 L12 64Z', CREAM(), 10) + flat('M64 20 L30 57 L50 57 L50 110 L58 110 L58 40Z', '#ffffff', 0.65));
icon('back', () => group('rotate(-90 64 64)', shape('M64 10 L116 64 L86 64 L86 116 L42 116 L42 64 L12 64Z', CREAM(), 10) + flat('M64 22 L30 57 L50 57 L50 108 L58 108 L58 40Z', '#ffffff', 0.65)));
icon('play', () => shape('M30 14 Q22 10 22 20 L22 108 Q22 118 30 114 L110 70 Q116 64 110 58Z', CREAM(), 10) + flat('M32 26 L32 62 L92 62Z', '#ffffff', 0.6));
const tri = (x, c) => shape(`M${x} 22 L${x} 106 L${x + 54} 64Z`, c, 10) + flat(`M${x + 7} 37 L${x + 7} 62 L${x + 39} 62Z`, '#ffffff', 0.6);
icon('fast', () => tri(10, CREAM()) + tri(62, CREAM()));
icon('skip', () => shape('M92 20 L114 20 L114 108 L92 108Z', CREAM(), 10) + shape('M14 18 L14 110 L84 64Z', CREAM(), 10) + flat('M22 34 L22 62 L66 62Z', '#ffffff', 0.6));
icon('check', () => tube('M22 68 L52 98 L106 32', '#5fe04a', 20) + line('M24 64 L52 92 L104 28', '#d8ffc0', 5, 0.8));
icon('close', () => tube('M28 28 L100 100 M100 28 L28 100', '#f2392e', 20, null) + line('M26 24 L60 58 M98 24 L72 50', '#ffc0a8', 5, 0.9));
icon('help', () => tube('M40 42 C40 10 92 10 92 42 C92 64 64 60 64 84', '#ffd23f', 17) + circle(64, 110, 11, '#ffd23f', 8));
icon('infinite', () => tube('M64 64 C44 36 14 36 14 64 C14 92 44 92 64 64 C84 36 114 36 114 64 C114 92 84 92 64 64Z', '#ffcf3a', 14, null) +
  line('M20 56 C24 44 42 44 56 60 M74 56 C86 44 104 44 108 56', '#fff8d0', 5, 0.9));
icon('gear', () => {
  let d = '';
  for (let i = 0; i < 8; i++) {
    const a = i * Math.PI / 4;
    d += (i ? ' L' : 'M') + P(40, a - 0.27) + ' L' + P(56, a - 0.17) + ' L' + P(56, a + 0.17) + ' L' + P(40, a + 0.27);
  }
  return shape(d + 'Z', STEEL(), 9) + circle(64, 64, 22, GOLD(), 8) + circle(64, 64, 8, INK, 0) + line('M34 52 A34 34 0 0 1 52 34', '#ffffff', 6, 0.9);
});
icon('shield', () => shape('M64 8 C82 20 98 22 114 22 C116 70 98 102 64 120 C30 102 12 70 14 22 C30 22 46 20 64 8Z', GOLD(), 10) +
  flat('M64 26 C76 34 88 36 100 37 C100 70 86 92 64 106Z', '#1d57b0') + flat('M64 26 C52 34 40 36 28 37 C28 70 42 92 64 106Z', '#4d9bf0') +
  flat('M64 40 L73 60 L64 88 L55 60Z', '#fff0a0'));
// Épée : lame, garde, poignée, pommeau (pointe vers le haut à droite)
const sword = () => {
  const s = shape('M64 -12 L75 6 L75 78 L53 78 L53 6Z', STEEL(), 9) + flat('M64 -4 L64 78 L71 78 L71 8Z', '#5f7188', 0.75) + line('M58 12 L58 70', '#ffffff', 4, 0.9) +
    shape('M54 88 L74 88 L72 116 L56 116Z', WOOD(), 8) + shape('M34 76 L94 76 L98 90 L30 90Z', GOLD(), 8) + circle(64, 122, 10, GOLD(), 8);
  return group('rotate(45 64 60) translate(64 60) scale(0.9) translate(-64 -56)', s);
};
icon('sword', sword);
icon('swords', () => group('translate(128 0) scale(-1 1)', sword()) + sword());
// Crâne : os, ou violet aux yeux verts pour les Morts-vivants
const skull = (bone, eye) => shape('M64 10 C26 10 10 36 12 62 C13 78 22 86 34 90 L34 112 Q34 118 40 118 L88 118 Q94 118 94 112 L94 90 C106 86 115 78 116 62 C118 36 102 10 64 10Z', bone, 10) +
  ell(42, 62, 15, 17, INK, 1, 10) + ell(86, 62, 15, 17, INK, 1, -10) + eye + flat('M64 76 L73 92 L55 92Z', INK) +
  line('M54 102 L54 114 M74 102 L74 114', INK, 6) + ell(44, 28, 16, 7, '#ffffff', 0.7, -25);
icon('skull', () => skull(grad('#ffffff', '#f3e6cc', '#b99c74'), ''));
icon('undead', () => skull(grad('#f0e4ff', '#b79af0', '#6a3fb8'), circle(43, 64, 8, '#8dff5a', 0) + circle(85, 64, 8, '#8dff5a', 0)));
icon('hourglass', () => shape('M30 20 L98 20 C98 46 78 54 72 64 C78 74 98 82 98 108 L30 108 C30 82 50 74 56 64 C50 54 30 46 30 20Z', grad('#e8fbff', '#8fd0ee'), 9) +
  flat('M42 38 L86 38 C82 48 70 54 64 62 C58 54 46 48 42 38Z', '#ffb21f') + flat('M64 78 C76 86 86 92 90 102 L38 102 C42 92 52 86 64 78Z', '#ff9a0a') + line('M64 60 L64 84', '#ffb21f', 5) +
  shape('M20 8 L108 8 L108 24 L20 24Z', GOLD(), 8) + shape('M20 104 L108 104 L108 120 L20 120Z', GOLD(), 8));
icon('flag', () => shape('M20 10 L34 10 L34 120 L20 120Z', WOOD(), 8) + shape('M34 18 C56 6 78 32 116 18 L100 46 L116 76 C78 88 56 62 34 76Z', RED(), 9) +
  line('M42 28 C60 20 76 36 98 30', '#ffd0b8', 6, 0.85) + circle(27, 10, 9, GOLD(), 7));
icon('target', () => circle(64, 64, 54, RED(), 9) + circle(64, 64, 39, '#fff4e0', 0) + circle(64, 64, 26, '#dd2a24', 0) + circle(64, 64, 12, '#fff4e0', 0) +
  line('M64 64 L108 20', INK, 15) + line('M66 62 L106 22', '#ffc730', 7) + shape('M98 8 L98 30 L120 30 L124 16 L112 16 L112 4Z', GOLD(), 6));
icon('sell', () => shape('M12 18 Q12 10 20 10 L62 10 L118 66 Q122 72 116 78 L78 116 Q72 122 66 116 L12 62Z', GOLD(), 10) + circle(36, 34, 10, INK, 0) + circle(36, 34, 5, '#fff0c0', 0) +
  line('M58 80 L82 56 M74 94 L96 72', '#a85600', 8));
icon('eye', () => shape('M6 64 C20 42 40 31 64 31 C88 31 108 42 122 64 C108 86 88 97 64 97 C40 97 20 86 6 64Z', grad('#ffffff', '#d8e4f0'), 10) + circle(64, 64, 25, grad('#6fd2ff', '#1560b8'), 7) + circle(64, 64, 11, '#0a0a1a', 0) + circle(55, 54, 7, '#ffffff', 0));
icon('lock', () => line('M38 60 L38 42 C38 8 90 8 90 42 L90 60', INK, 27) + line('M38 60 L38 42 C38 8 90 8 90 42 L90 60', '#c3d0de', 13) + line('M36 50 L36 42 C38 18 58 14 68 17', '#ffffff', 4, 0.9) +
  shape('M18 54 L110 54 Q114 54 114 60 L110 112 Q109 120 102 120 L26 120 Q19 120 18 112 L14 60 Q14 54 18 54Z', GOLD(), 10) + circle(64, 80, 10, INK, 0) + flat('M59 82 L69 82 L73 104 L55 104Z', INK));
icon('trophy', () => line('M34 26 C4 22 8 66 42 66 M94 26 C124 22 120 66 86 66', INK, 21) + line('M34 26 C4 22 8 66 42 66 M94 26 C124 22 120 66 86 66', '#f0a41c', 9) +
  shape('M56 74 L72 74 L76 102 L52 102Z', grad('#ffc730', '#b86a08'), 8) + shape('M28 10 L100 10 C100 54 90 82 64 82 C38 82 28 54 28 10Z', GOLD(), 10) +
  shape('M32 100 L96 100 L100 120 L28 120Z', WOOD(), 9) + line('M42 22 C42 42 46 56 54 64', '#ffffff', 8, 0.8));
icon('book', () => shape('M20 18 Q20 8 32 8 L108 8 L108 118 L32 118 Q20 118 20 106Z', grad('#a35cf0', '#5a1fa8'), 10) + flat('M28 100 L102 100 L102 112 L32 112 Q26 112 26 106 Q26 100 32 100Z', '#fff0cf') +
  line('M36 14 L36 96', '#3d1278', 6) + star(70, 54, 24, 11, 5) + line('M46 16 L98 16', '#e3c4ff', 5, 0.7));
icon('home', () => shape('M24 60 L104 60 L104 116 L24 116Z', grad('#ffeec4', '#d99f58'), 10) + shape('M54 78 L78 78 L78 116 L54 116Z', WOOD(), 7) + shape('M84 14 L98 14 L98 40 L84 32Z', '#9a8a80', 7) +
  shape('M64 8 L122 60 L106 70 L64 34 L22 70 L6 60Z', RED(), 10) + line('M22 56 L62 22', '#ffd0b8', 5, 0.8));
icon('school', () => shape('M32 60 L96 60 L96 92 C84 108 44 108 32 92Z', grad('#3f6fd0', '#1a3478'), 9) + shape('M64 18 L124 50 L64 82 L4 50Z', grad('#7fb4ff', '#2f5fc8'), 10) +
  line('M64 50 L106 60 L106 90', INK, 13) + line('M64 50 L106 60 L106 90', '#ffc730', 6) + shape('M98 88 L114 88 L118 112 L94 112Z', GOLD(), 7));
icon('exit', () => shape('M16 10 L84 10 L84 118 L16 118Z', WOOD(), 10) + line('M38 20 L38 108 M60 20 L60 108', '#5a2c0c', 4) + circle(70, 66, 6, '#ffc730', 4) +
  shape('M92 34 L122 64 L92 94 L92 76 L62 76 L62 52 L92 52Z', CREAM(), 9));
icon('music', () => shape('M44 22 L110 8 L110 88 L96 88 L96 40 L58 48 L58 102 L44 102Z', GOLD(), 9) + `<g transform="rotate(-18 40 102)"><ellipse cx="40" cy="102" rx="24" ry="17" fill="#ffb21f" stroke="${INK}" stroke-width="9"/></g>` +
  `<g transform="rotate(-18 92 88)"><ellipse cx="92" cy="88" rx="24" ry="17" fill="#ffb21f" stroke="${INK}" stroke-width="9"/></g>` + ell(34, 96, 8, 4, '#ffffff', 0.8, -18) + ell(86, 82, 8, 4, '#ffffff', 0.8, -18));
icon('sound', () => shape('M10 44 L34 44 L66 14 L66 114 L34 84 L10 84Z', STEEL(), 10) + tube('M82 44 C92 54 92 74 82 84', '#ffc730', 8, null) + tube('M98 26 C120 48 120 80 98 102', '#ffc730', 8, null));
icon('vibrate', () => shape('M40 8 L88 8 Q96 8 96 16 L96 112 Q96 120 88 120 L40 120 Q32 120 32 112 L32 16 Q32 8 40 8Z', STEEL(), 9) + flat('M42 24 L86 24 L86 96 L42 96Z', '#1a66c4') + flat('M42 24 L80 24 L42 74Z', '#7fd0ff', 0.8) +
  circle(64, 107, 5, INK, 0) + tube('M17 44 L9 64 L17 84 M111 44 L119 64 L111 84', '#ffc730', 6, null));
icon('delete', () => shape('M24 38 L104 38 L96 112 Q95 120 88 120 L40 120 Q33 120 32 112Z', STEEL(), 10) + line('M48 54 L51 104 M64 54 L64 104 M80 54 L77 104', '#4a5a70', 7) +
  shape('M14 22 L48 22 L52 10 L76 10 L80 22 L114 22 L114 38 L14 38Z', RED(), 9));
icon('spark', () => shape('M6 100 C20 91 42 87 64 87 C86 87 108 91 122 100 C112 114 88 119 64 119 C40 119 16 114 6 100Z', grad('#8f9cff', '#4a50d8'), 9) + shape('M30 94 C44 62 46 36 78 6 C82 20 96 22 102 34 C92 32 86 36 86 46 C88 66 94 80 98 94 C80 102 48 102 30 94Z', grad('#c4ceff', '#6f7cff', '#4048d0'), 9) +
  flat('M33 86 C52 93 78 93 95 86 L98 96 C78 103 50 103 30 96Z', '#ffc730') + star(64, 64, 17, 8, 4) + circle(78, 36, 4, '#ffe680', 0) + line('M52 50 C58 36 62 28 72 18', '#ffffff', 5, 0.6));
icon('touch', () => shape('M46 70 L46 20 C46 4 68 4 68 20 L68 52 C76 46 84 50 86 56 C94 52 102 56 103 64 C112 62 118 68 118 78 C118 104 106 122 80 122 C56 122 46 112 34 94 L18 72 C12 60 26 52 34 60Z', grad('#ffffff', '#ffe6c8', '#e8b88a'), 9) +
  line('M68 54 L68 72 M86 60 L86 74 M103 66 L103 78', INK, 5) + line('M54 20 L54 60', '#ffffff', 5, 0.9));
icon('person', () => shape('M60 22 C64 2 104 0 112 34 C100 26 84 28 72 34Z', RED(), 8) + shape('M64 20 C30 20 18 46 20 74 L24 108 L52 120 L64 100 L76 120 L104 108 L108 74 C110 46 98 20 64 20Z', STEEL(), 10) +
  flat('M26 62 L58 70 L58 80 L30 76Z M102 62 L70 70 L70 80 L98 76Z', INK) + shape('M58 18 L70 18 L70 96 L64 104 L58 96Z', GOLD(), 5) + ell(40, 42, 6, 13, '#ffffff', 0.85, 25) + line('M38 92 L38 102 M90 92 L90 102', '#4a5a70', 5));
icon('paw', () => {
  const c = () => grad('#ffd0a0', '#ff8a3c', '#c24e10');
  const toe = (x, y, rx, ry, a) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${c()}" stroke="${INK}" stroke-width="9" transform="rotate(${a} ${x} ${y})"/>` + ell(x - 4, y - 7, 4, 6, '#ffffff', 0.65, a);
  return toe(20, 58, 13, 18, -25) + toe(47, 28, 14, 20, -8) + toe(81, 28, 14, 20, 8) + toe(108, 58, 13, 18, 25) +
    shape('M64 56 C84 56 92 76 102 88 C112 104 100 120 84 116 C70 112 58 112 44 116 C28 120 16 104 26 88 C36 76 44 56 64 56Z', c(), 9) + ell(50, 80, 6, 11, '#ffffff', 0.6, 35);
});
icon('leaf', () => shape('M18 110 C2 50 40 8 116 10 C122 84 82 122 34 100 L20 120 L10 114Z', grad('#c8f77a', '#5cc832', '#1f7a22'), 10) + line('M22 108 C40 76 64 52 96 30', '#1c6a1c', 6) +
  line('M48 74 L46 46 M66 57 L68 32 M52 72 L82 78 M70 54 L98 56', '#1c6a1c', 4) + line('M26 72 C30 44 54 26 84 20', '#f2ffc8', 5, 0.8));
icon('chip', () => line('M64 26 L64 10', INK, 13) + circle(64, 10, 8, '#ff5a3c', 6) + shape('M8 56 L22 56 L22 88 L8 88Z M106 56 L120 56 L120 88 L106 88Z', GOLD(), 8) +
  shape('M34 24 L94 24 Q108 24 108 38 L108 104 Q108 118 94 118 L34 118 Q20 118 20 104 L20 38 Q20 24 34 24Z', grad('#e4f4ff', '#7fb4dc', '#3a6a98'), 10) +
  flat('M30 48 L98 48 L98 76 L30 76Z', '#0c1c30') + circle(46, 62, 9, '#4df0ff', 0) + circle(82, 62, 9, '#4df0ff', 0) + flat('M36 90 L92 90 L92 106 L36 106Z', '#0c1c30') + line('M50 92 L50 104 M64 92 L64 104 M78 92 L78 104', '#8fc4e8', 5) +
  line('M34 34 L78 34', '#ffffff', 6, 0.85));
icon('grid', () => {
  const card = (c, rot, dx) => group(`rotate(${rot} 64 120) translate(${dx} 0)`, shape('M38 18 L90 18 Q98 18 98 26 L98 104 Q98 112 90 112 L38 112 Q30 112 30 104 L30 26 Q30 18 38 18Z', c, 9));
  return card(grad('#7fb4ff', '#2450b0'), -20, -8) + card(grad('#ff9a70', '#b8281c'), 18, 8) + card(grad('#fff6dc', '#e8bc78'), 0, 0) + star(64, 66, 24, 11, 5);
});
icon('flame', () => shape('M66 4 C72 34 112 48 110 84 C108 110 88 122 64 122 C40 122 18 108 18 80 C18 62 30 52 34 36 C42 42 46 48 48 56 C58 44 66 26 66 4Z', grad('#ffd23f', '#ff6a1a', '#c81e10'), 10) +
  flat('M66 50 C70 68 90 74 88 94 C86 110 76 116 64 116 C50 116 40 108 40 92 C40 82 48 76 50 68 C56 72 58 76 58 80 C64 72 66 62 66 50Z', '#ffe04a') + flat('M65 84 C68 92 76 96 74 104 C72 112 56 112 54 102 C53 94 62 92 65 84Z', '#fffbe0'));

fs.mkdirSync(OUT, { recursive: true });
for (const k in icons) fs.writeFileSync(path.join(OUT, k + '.svg'), icons[k]);
console.log(Object.keys(icons).length + ' icônes');
