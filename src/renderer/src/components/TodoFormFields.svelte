<script lang="ts">
  import { onMount } from 'svelte'
  import { companies, projects, selectedProject } from '../stores'

  let {
    title = $bindable(''),
    description = $bindable(''),
    startDate = $bindable(''),
    startTime = $bindable(''),
    projectId = $bindable(''),
    companyId = $bindable(''),
    taskDefinitionId = $bindable(''),
    titleInput = $bindable(),
    requiredLink = false,
  }: {
    title: string
    description: string
    startDate: string
    startTime: string
    projectId: string
    companyId: string
    taskDefinitionId: string
    titleInput?: HTMLInputElement
    requiredLink?: boolean
  } = $props()

  let companyOptions: DBCompany[] = $state([])
  let projectOptions: DBProject[] = $state([])
  let taskOptions: DBTaskDefinition[] = $state([])
  let companyMenuOpen = $state(false)
  let projectMenuOpen = $state(false)
  let taskMenuOpen = $state(false)

  const projectsForCompany = $derived(
    projectOptions
      .filter(project => project.companyId === companyId)
      .sort((a, b) => a.name.localeCompare(b.name)),
  )

  const selectedCompanyLabel = $derived.by(() => {
    if (!companyId) return requiredLink ? 'Select a company' : 'No company'
    return (
      companyOptions.find(company => company.id === companyId)?.name ||
      (requiredLink ? 'Select a company' : 'No company')
    )
  })

  const selectedProjectLabel = $derived.by(() => {
    if (!projectId) return requiredLink ? 'Select a project' : 'No project'
    const project = projectsForCompany.find(option => option.id === projectId)
    if (!project) return requiredLink ? 'Select a project' : 'No project'
    return project.name
  })

  const selectedTaskLabel = $derived.by(() => {
    if (!taskDefinitionId) return 'New task'
    const task = taskOptions.find(option => option.id === taskDefinitionId)
    if (!task) return 'New task'
    return task.issueKey ? `${task.issueKey} · ${task.name}` : task.name
  })

  function closeMenus() {
    companyMenuOpen = false
    projectMenuOpen = false
    taskMenuOpen = false
  }

  function syncCompanyFromProject() {
    if (!projectId) return
    const project = projectOptions.find(option => option.id === projectId)
    if (project) {
      companyId = project.companyId
      return
    }
    projectId = ''
    taskDefinitionId = ''
  }

  function chooseCompany(id: string) {
    companyId = id
    closeMenus()
    if (!id) {
      projectId = ''
      taskDefinitionId = ''
      return
    }
    const current = projectOptions.find(option => option.id === projectId)
    if (!current || current.companyId !== id) {
      projectId = ''
      taskDefinitionId = ''
    }
  }

  function chooseProject(id: string) {
    projectId = id
    taskDefinitionId = ''
    closeMenus()
  }

  function chooseNewTask() {
    taskDefinitionId = ''
    closeMenus()
    titleInput?.focus()
  }

  function chooseTask(task: DBTaskDefinition) {
    taskDefinitionId = task.id
    title = task.name
    closeMenus()
  }

  async function loadTaskOptions() {
    if (!window.electron || !projectId) {
      taskOptions = []
      return
    }
    try {
      taskOptions = (await window.electron.getTaskDefinitions(projectId))
        .filter(task => task.status === 'active')
        .sort((a, b) => a.name.localeCompare(b.name))
      if (
        taskDefinitionId &&
        taskOptions.length > 0 &&
        !taskOptions.some(task => task.id === taskDefinitionId)
      ) {
        taskDefinitionId = ''
      }
    } catch (error) {
      console.error('Error loading tasks for todos:', error)
      taskOptions = []
    }
  }

  async function loadLinkOptions() {
    if (!window.electron) return
    try {
      companyOptions = (await window.electron.getCompanies('active')).sort(
        (a, b) => a.name.localeCompare(b.name),
      )
      projectOptions = await window.electron.getProjects()
      syncCompanyFromProject()
      if (
        companyId &&
        !companyOptions.some(company => company.id === companyId)
      ) {
        companyId = ''
        projectId = ''
        taskDefinitionId = ''
      }
      if (
        projectId &&
        !projectOptions.some(project => project.id === projectId)
      ) {
        projectId = ''
        taskDefinitionId = ''
      }
      await loadTaskOptions()
    } catch (error) {
      console.error('Error loading companies and projects for todos:', error)
    }
  }

  onMount(() => {
    const unsubscribeProjects = projects.subscribe(() => {
      loadLinkOptions()
    })
    const unsubscribeCompanies = companies.subscribe(() => {
      loadLinkOptions()
    })
    titleInput?.focus()
    return () => {
      unsubscribeProjects()
      unsubscribeCompanies()
    }
  })

  $effect(() => {
    if (!startDate) {
      startTime = ''
    }
  })

  $effect(() => {
    projectId
    loadTaskOptions()
  })

  $effect(() => {
    if (!taskDefinitionId) return
    const selected = taskOptions.find(task => task.id === taskDefinitionId)
    if (selected && title.trim() !== selected.name) {
      taskDefinitionId = ''
    }
  })
</script>

<div class="form-control mt-4">
  <label class="label" for="todoCompany">
    <span class="label-text">Company</span>
  </label>
  <button
    id="todoCompany"
    type="button"
    class="select select-bordered w-full text-left"
    aria-haspopup="listbox"
    aria-expanded={companyMenuOpen}
    onclick={() => {
      companyMenuOpen = !companyMenuOpen
      projectMenuOpen = false
      taskMenuOpen = false
    }}
  >
    {selectedCompanyLabel}
  </button>
  {#if companyMenuOpen}
    <ul
      class="menu bg-base-200 rounded-box mt-2 max-h-48 w-full overflow-y-auto border border-base-300"
      role="listbox"
    >
      {#if !requiredLink}
        <li>
          <button
            type="button"
            class={companyId === '' ? 'menu-active' : ''}
            onclick={() => chooseCompany('')}
          >
            No company
          </button>
        </li>
      {/if}
      {#each companyOptions as company (company.id)}
        <li>
          <button
            type="button"
            class={companyId === company.id ? 'menu-active' : ''}
            onclick={() => chooseCompany(company.id)}
          >
            {company.name}
          </button>
        </li>
      {/each}
    </ul>
  {/if}
</div>
{#if companyId}
  <div class="form-control mt-4">
    <label class="label" for="todoProject">
      <span class="label-text">Project</span>
    </label>
    <button
      id="todoProject"
      type="button"
      class="select select-bordered w-full text-left"
      aria-haspopup="listbox"
      aria-expanded={projectMenuOpen}
      onclick={() => {
        projectMenuOpen = !projectMenuOpen
        companyMenuOpen = false
        taskMenuOpen = false
      }}
    >
      {selectedProjectLabel}
    </button>
    {#if projectMenuOpen}
      <ul
        class="menu bg-base-200 rounded-box mt-2 max-h-48 w-full overflow-y-auto border border-base-300"
        role="listbox"
      >
        {#if !requiredLink}
          <li>
            <button
              type="button"
              class={projectId === '' ? 'menu-active' : ''}
              onclick={() => chooseProject('')}
            >
              No project
            </button>
          </li>
        {/if}
        {#each projectsForCompany as project (project.id)}
          <li>
            <button
              type="button"
              class={projectId === project.id ? 'menu-active' : ''}
              onclick={() => chooseProject(project.id)}
            >
              {project.name}{$selectedProject?.id === project.id
                ? ' (selected)'
                : ''}
            </button>
          </li>
        {/each}
      </ul>
    {/if}
  </div>
{/if}
{#if projectId}
  <div class="form-control mt-4">
    <label class="label" for="todoTask">
      <span class="label-text">Task</span>
    </label>
    <button
      id="todoTask"
      type="button"
      class="select select-bordered w-full text-left"
      aria-haspopup="listbox"
      aria-expanded={taskMenuOpen}
      onclick={() => {
        taskMenuOpen = !taskMenuOpen
        companyMenuOpen = false
        projectMenuOpen = false
      }}
    >
      {selectedTaskLabel}
    </button>
    {#if taskMenuOpen}
      <ul
        class="menu bg-base-200 rounded-box mt-2 max-h-48 w-full overflow-y-auto border border-base-300"
        role="listbox"
      >
        <li>
          <button
            type="button"
            class={taskDefinitionId === '' ? 'menu-active' : ''}
            onclick={chooseNewTask}
          >
            New task
          </button>
        </li>
        {#each taskOptions as task (task.id)}
          <li>
            <button
              type="button"
              class={taskDefinitionId === task.id ? 'menu-active' : ''}
              onclick={() => chooseTask(task)}
            >
              {task.issueKey ? `${task.issueKey} · ${task.name}` : task.name}
            </button>
          </li>
        {/each}
      </ul>
    {/if}
  </div>
{/if}
<div class="form-control mt-4">
  <label class="label" for="todoTitle">
    <span class="label-text">Title</span>
  </label>
  <input
    id="todoTitle"
    bind:this={titleInput}
    type="text"
    bind:value={title}
    class="input input-bordered"
    required
  />
</div>
<div class="form-control mt-4">
  <label class="label" for="todoDescription">
    <span class="label-text">Description</span>
  </label>
  <textarea
    id="todoDescription"
    bind:value={description}
    class="textarea textarea-bordered"
    rows="3"></textarea>
</div>
<div class="grid grid-cols-2 gap-4 mt-4">
  <div class="form-control">
    <label class="label" for="todoStartDate">
      <span class="label-text">Start date</span>
    </label>
    <input
      id="todoStartDate"
      type="date"
      bind:value={startDate}
      class="input input-bordered"
    />
  </div>
  <div class="form-control">
    <label class="label" for="todoStartTime">
      <span class="label-text">Start time</span>
    </label>
    <input
      id="todoStartTime"
      type="time"
      bind:value={startTime}
      class="input input-bordered"
      disabled={!startDate}
    />
  </div>
</div>
