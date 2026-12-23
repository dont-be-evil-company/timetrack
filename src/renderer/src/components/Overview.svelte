<script lang="ts">
  import ActiveTasks from './ActiveTasks.svelte'
  import Companies from './Companies.svelte'
  import Projects from './Projects.svelte'
  import Tasks from './Tasks.svelte'
  import Todos from './Todos.svelte'
</script>

<div class="space-y-6">
  <Todos />
  <ActiveTasks />
  <Companies />
  <Projects />
  <Tasks />
</div>
