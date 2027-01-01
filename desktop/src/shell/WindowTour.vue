<script setup lang="ts">
import { ProductJourney, defineJourney, useProductJourney } from '@lovince/product-journey'
import '@lovince/product-journey/style.css'
import { onMounted, watch } from 'vue'
import { markTourSeen, tour } from './tour'

const id = 'darkmatter-window'

const steps = defineJourney([
  {
    id: 'files',
    target: '[data-tour="files"]',
    title: 'Your files',
    description: 'Click a file to open it. Right-click for New File, Rename and Move to Bin. Ctrl+B hides the list.',
    placement: 'right',
    onMissing: 'skip',
  },
  {
    id: 'search',
    target: '[data-tour="search"]',
    title: 'Find anything',
    description: 'Search files and every command here, or press Ctrl+Shift+P. In a file, Space types a space, so use this instead of Space shortcuts.',
    placement: 'bottom',
    onMissing: 'skip',
  },
  {
    id: 'claude',
    target: '[data-tour="claude"]',
    title: 'Claude beside your code',
    description: 'Opens Claude in a panel (Alt+C). It starts in auto mode and shows Accept and Reject for the changes it suggests.',
    placement: 'bottom',
    onMissing: 'skip',
  },
  {
    id: 'preview',
    target: '[data-tour="preview"]',
    title: 'See your app',
    description: 'Runs your dev script and shows the app beside the code. Alt+click the page to open the code behind it.',
    placement: 'bottom',
    onMissing: 'skip',
  },
  {
    id: 'git',
    target: '[data-tour="git"]',
    title: 'Source Control',
    description: 'Stage, commit, pull and push. The History list below your changes shows every commit with its branch graph.',
    placement: 'right',
    onMissing: 'skip',
  },
  {
    id: 'map',
    target: '[data-tour="map"]',
    title: 'Code Map',
    description: 'Shows how the files in this project use each other, inside the window (Alt+M).',
    placement: 'right',
    onMissing: 'skip',
  },
  {
    id: 'extensions',
    target: '[data-tour="extensions"]',
    title: 'Languages and tools',
    description: 'Install or remove extensions. Click one to see what it adds and what it needs.',
    placement: 'right',
    onMissing: 'skip',
  },
  {
    id: 'tabs',
    target: '[data-tour="tabs"]',
    title: 'Arrange the window',
    description: 'Drag a tab to an edge to open it beside another file. Drag Claude, the terminal or the preview by their title bars.',
    placement: 'bottom',
    onMissing: 'skip',
  },
  {
    id: 'status',
    target: '[data-tour="status"]',
    title: 'What is going on',
    description: 'Your branch, problems, cursor position, language tools and whether Claude can see your editor. Ctrl+` opens the terminal.',
    placement: 'top',
    onMissing: 'skip',
  },
  {
    id: 'help',
    target: '[data-tour="help"]',
    title: 'Come back any time',
    description: 'Help has the full guide to this window and this tour.',
    placement: 'right',
    onMissing: 'skip',
  },
])

const journey = useProductJourney({ id, steps, persist: true })

watch(
  () => tour.requests,
  () => void journey.restart(),
)

onMounted(() => {
  markTourSeen()
  if (tour.requests > 0) void journey.restart()
})
</script>

<template>
  <ProductJourney
    :id="id"
    :steps="steps"
    welcome
    persist
    auto-start
    progress-variant="dots"
    welcome-title="Welcome to Darkmatter"
    welcome-description="A quick look at where everything is. It takes about a minute."
    welcome-duration="1 minute"
    show-complete
    complete-title="You are all set"
    complete-description="Open Help on the left side any time for the guide or to take this tour again."
  />
</template>

<style>
:root {
  --journey-primary: var(--lovince-color-accent);
  --journey-background: var(--lovince-color-surface-raised);
  --journey-text: var(--lovince-color-fg);
  --journey-radius: 10px;
  --journey-overlay-blur: 2px;
  --journey-tooltip-width: 24rem;
}

.journey-tooltip__foot {
  flex-wrap: wrap;
}

.journey-tooltip__actions {
  margin-left: auto;
}
</style>
