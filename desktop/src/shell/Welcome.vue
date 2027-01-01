<script setup lang="ts">
import { LvButton } from '@lovince/ui-vue/button'
import AppIcon from './AppIcon.vue'
import { LvIcon } from '@lovince/icons/vue'
import { act, claude, run, shell } from './state'

const shortcuts = [
  { keys: 'Ctrl Shift P', label: 'Search files and commands' },
  { keys: 'Ctrl P', label: 'Open a file' },
  { keys: 'Ctrl B', label: 'Show or hide files' },
  { keys: 'Space c w', label: 'Preview the app' },
  { keys: 'Alt C', label: 'Open or close Claude' },
] as const

const heading = 'mb-2.5 text-xs font-semibold uppercase tracking-[0.06em] text-muted-foreground'
const link = '-ml-2 flex h-8 w-full cursor-pointer items-center gap-2.5 rounded-md px-2 text-left text-sm text-primary-ink hover:bg-hover'
</script>

<template>
  <section class="absolute inset-0 z-2 cursor-default overflow-auto bg-background" aria-label="Welcome">
    <div class="mx-auto max-w-[760px] px-10 pt-[clamp(32px,10vh,96px)] pb-12">
      <h1 class="text-[32px] font-[650] tracking-[-0.02em]">Darkmatter</h1>
      <p class="mt-1.5 mb-10 text-[15px] text-muted-foreground">Edit, run and preview your project.</p>

      <div class="grid grid-cols-1 gap-6 min-[721px]:grid-cols-2 min-[721px]:gap-12">
        <div>
          <h2 :class="heading">Start</h2>
          <LvButton :class="link" @click="act('new_file')"><AppIcon name="newFile" :size="16" />New file</LvButton>
          <LvButton :class="link" @click="run('File', 'Open Folder')"><LvIcon name="folder" :size="16" />Open folder…</LvButton>
          <LvButton :class="link" @click="run('File', 'Open Project')"><LvIcon name="home" :size="16" />Open project…</LvButton>
          <LvButton :class="link" @click="run('View', 'App Preview')"><AppIcon name="play" :size="16" />Preview this app</LvButton>
          <LvButton :class="link" @click="claude('toggle')"><LvIcon name="spark" :size="16" />Ask Claude</LvButton>

          <h2 :class="[heading, 'mt-8']">Shortcuts</h2>
          <dl class="grid grid-cols-[1fr_auto] gap-x-4 gap-y-2 text-[13px]">
            <template v-for="item in shortcuts" :key="item.keys">
              <dt class="text-muted-foreground">{{ item.label }}</dt>
              <dd><kbd class="rounded-sm border border-border bg-card px-1.5 py-0.5 font-sans text-[11px]">{{ item.keys }}</kbd></dd>
            </template>
          </dl>
        </div>

        <div>
          <h2 :class="heading">Recent</h2>
          <p v-if="!shell.state?.recent.length" class="text-[13px] text-muted-foreground">Projects you open appear here.</p>
          <LvButton
            v-for="project in shell.state?.recent ?? []"
            :key="project.path"
            class="-ml-2 flex w-full cursor-pointer flex-col items-start gap-0.5 rounded-md p-2 text-left hover:bg-hover"
            @click="act('open_project', { path: project.path })"
          >
            <span class="text-sm text-primary-ink">{{ project.name }}</span>
            <span class="max-w-full truncate text-xs text-muted-foreground">{{ project.path.replace(/^\/home\/[^/]+/, '~') }}</span>
          </LvButton>
        </div>
      </div>
    </div>
  </section>
</template>
