#!/usr/bin/env bash
set -euo pipefail

consumer=$(mktemp -d)
trap 'rm -rf "$consumer"' EXIT
pnpm pack --pack-destination "$consumer"
cd "$consumer"
echo '{"private":true,"type":"module"}' > package.json
pnpm add ./scroll-slides-*.tgz vue@3.5.26 vite@6.4.1

# Exercise the package root and the stylesheet path used by consumers.
echo '<div id="app"></div><script type="module" src="/main.js"></script>' > index.html
cat > main.js <<'JS'
import { createApp, h } from 'vue';
import { ScrollSlide } from 'scroll-slides';
import 'scroll-slides/dist/scroll-slides.css';

createApp(() => h(ScrollSlide, { itemCount: 1 }, { item: () => 'Slide content' })).mount('#app');
JS
pnpm exec vite build
node -e "require('node:assert/strict').ok(require('scroll-slides').ScrollSlide)"

node --input-type=module <<'JS'
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { h } from 'vue';
import { renderToString } from 'vue/server-renderer';
import { ScrollSlide } from 'scroll-slides';

const pkg = JSON.parse(readFileSync('node_modules/scroll-slides/package.json', 'utf8'));
assert.ok(!Object.hasOwn(pkg.dependencies ?? {}, pkg.name));
assert.ok(!Object.hasOwn(pkg.pnpm?.overrides ?? {}, pkg.name));
const html = await renderToString(h(ScrollSlide, { itemCount: 2 }, { item: () => 'Slide content' }));
assert.equal(html.match(/Slide content/g)?.length, 2);
JS
