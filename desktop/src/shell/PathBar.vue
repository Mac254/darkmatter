<script setup lang="ts">
import { quietButton } from './ui'
import { LvButton } from '@lovince/ui-vue/button'
import { computed } from 'vue'
import Tip from './Tip.vue'
import { reveal } from './files'
import { fileGlyph } from './glyphs'
import { act, focusEditor, shell } from './state'

interface Crumb {
  readonly name: string
  readonly path: string
}

const crumbs = computed<readonly Crumb[]>(() => {
  const state = shell.state
  if (!state || !state.file.editing || !state.file.path.startsWith(`${state.root}/`)) return []
  const parts = state.file.path.slice(state.root.length + 1).split('/')
  return parts.map((name, index) => ({ name, path: `${state.root}/${parts.slice(0, index + 1).join('/')}` }))
})

const go = (direction: 'back' | 'forward') => {
  void act(direction)
  focusEditor()
}

const nav = `grid size-[22px] place-items-center rounded-sm text-base/none ${quietButton}`
const crumbButton = 'inline-flex h-5 max-w-[220px] cursor-pointer items-center gap-1 truncate rounded-sm px-1 hover:bg-hover hover:text-foreground'
</script>

<template>
  <nav v-if="shell.state && !shell.state.welcome" class="flex h-[26px] items-center gap-0.5 border-b border-border/60 bg-background pr-2 pl-1 text-xs text-muted-foreground" aria-label="File path">
    <Tip label="Go back" keys="Alt ←">
      <LvButton :class="nav" aria-label="Go back" @click="go('back')">‹</LvButton>
    </Tip>
    <Tip label="Go forward" keys="Alt →">
      <LvButton :class="nav" aria-label="Go forward" @click="go('forward')">›</LvButton>
    </Tip>
    <ol class="ml-1.5 flex min-w-0 list-none items-center overflow-hidden whitespace-nowrap p-0">
      <li class="flex min-w-0 items-center">
        <Tip label="Show in the file list">
          <LvButton :class="crumbButton" @click="reveal(crumbs[0]?.path ?? '')">{{ shell.state.project }}</LvButton>
        </Tip>
      </li>
      <li v-for="(crumb, index) in crumbs" :key="crumb.path" class="flex min-w-0 items-center">
        <span class="px-0.5 text-subtle-foreground" aria-hidden="true">›</span>
        <Tip label="Show in the file list">
          <LvButton :class="[crumbButton, { 'text-foreground': index === crumbs.length - 1 }]" @click="reveal(crumb.path)">
            <span
              v-if="index === crumbs.length - 1"
              class="font-icons"
              :style="{ color: fileGlyph({ name: crumb.name, path: crumb.path, folder: false }).color }"
              aria-hidden="true"
              >{{ fileGlyph({ name: crumb.name, path: crumb.path, folder: false }).icon }}</span
            >{{ crumb.name }}
          </LvButton>
        </Tip>
      </li>
    </ol>
  </nav>
</template>
