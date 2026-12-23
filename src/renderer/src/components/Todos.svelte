<script lang="ts">
  import { onMount } from 'svelte'
  import {
    activeTasks,
    companies,
    projects,
    selectedCompany,
    selectedPanel,
    selectedProject,
    selectedTask,
    selectedTaskDefinition,
    taskDefinitions,
    tasks,
    todos,
  } from '../stores'
  import AddTodoModal from './modals/AddTodoModal.svelte'
  import EditTodoModal from './modals/EditTodoModal.svelte'
  import DeleteTodoModal from './modals/DeleteTodoModal.svelte'
  import {
    formatTodoProject,
    formatTodoWhen,
    todoGroup,
    type TodoGroup,
  } from '../lib/todos'
  import { Check, Play, Plus, SquarePen, Trash, Undo2 } from '@lucide/svelte'

  let todoList: DBTodo[] = $state([])
  let runningTasks: ActiveTask[] = $state([])
  let now = $state(new Date())
  let showCompleted = $state(false)
  let startingId: string | null = $state(null)
  let modalType: 'add' | 'edit' | 'delete' | null = $state(null)
  let activeTodo: DBTodo | null = $state(null)

  const groups: { id: TodoGroup; label: string }[] = [
    { id: 'overdue', label: 'Overdue' },
    { id: 'today', label: 'Today' },
    { id: 'upcoming', label: 'Upcoming' },
    { id: 'nodate', label: 'No date' },
  ]

  todos.subscribe(value => {
    todoList = value
  })

  activeTasks.subscribe(value => {
    runningTasks = value
  })

  const runningDefinitionIds = $derived(
    new Set(
      runningTasks
        .map(task => task.taskDefinitionId)
        .filter(taskDefinitionId => taskDefinitionId !== ''),
    ),
  )

  const visibleTodos = $derived(
    todoList.filter(
      item =>
        !item.taskDefinitionId ||
        !runningDefinitionIds.has(item.taskDefinitionId),
    ),
  )

  const groupedTodos = $derived.by(() => {
    const grouped: Record<TodoGroup, DBTodo[]> = {
      overdue: [],
      today: [],
      upcoming: [],
      nodate: [],
      completed: [],
    }
    for (const item of visibleTodos) {
      grouped[todoGroup(item, now)].push(item)
    }
    return grouped
  })

  const openCount = $derived(
    groupedTodos.overdue.length +
      groupedTodos.today.length +
      groupedTodos.upcoming.length +
      groupedTodos.nodate.length,
  )

  onMount(() => {
    fetchTodos()
    fetchActiveTasks()
    const unsubscribeProjects = projects.subscribe(() => {
      fetchTodos()
    })
    const unsubscribeCompanies = companies.subscribe(() => {
      fetchTodos()
    })
    const timer = setInterval(() => {
      now = new Date()
    }, 30000)
    return () => {
      unsubscribeProjects()
      unsubscribeCompanies()
      clearInterval(timer)
    }
  })

  async function fetchTodos() {
    if (!window.electron) return
    try {
      todos.set(await window.electron.getTodos())
    } catch (error) {
      console.error('Error loading todos:', error)
    }
  }

  async function fetchActiveTasks() {
    if (!window.electron) return
    try {
      activeTasks.set(await window.electron.getActiveTasks())
    } catch (error) {
      console.error('Error loading active tasks:', error)
    }
  }

  function canStart(item: DBTodo): boolean {
    return Boolean(item.companyId && item.projectId)
  }

  function openEdit(item: DBTodo) {
    activeTodo = item
    modalType = 'edit'
  }

  function openDelete(item: DBTodo) {
    activeTodo = item
    modalType = 'delete'
  }

  async function closeModal() {
    modalType = null
    activeTodo = null
  }

  async function handleModalSuccess() {
    modalType = null
    activeTodo = null
    await fetchTodos()
  }

  async function toggleCompleted(item: DBTodo) {
    const result = await window.electron.editTodo({
      id: item.id,
      title: item.title,
      description: item.description,
      startDate: item.startDate,
      startTime: item.startTime,
      projectId: item.projectId,
      companyId: item.companyId,
      taskDefinitionId: item.taskDefinitionId,
      completed: !item.completed,
    })
    if (result.success) {
      await fetchTodos()
    }
  }

  async function startTodo(item: DBTodo) {
    if (!window.electron || startingId || !canStart(item)) return
    startingId = item.id
    try {
      const result = await window.electron.startTodo(item.id)
      if (!result.success) return

      selectedCompany.set(result.company)
      selectedProject.set(result.project)
      selectedTaskDefinition.set(result.taskDefinition)
      selectedTask.set(result.task)
      selectedPanel.set('Overview')

      todos.set(await window.electron.getTodos())
      activeTasks.set(await window.electron.getActiveTasks())
      companies.set(await window.electron.getCompanies('active'))
      projects.set(
        await window.electron.getProjects(result.company.id, 'active'),
      )
      taskDefinitions.set(
        (await window.electron.getTaskDefinitions(result.project.id)).filter(
          taskDef => taskDef.status === 'active',
        ),
      )
      tasks.set(
        (await window.electron.getTasksToday(result.project.id)).filter(
          task => task.status === 'active',
        ),
      )
    } catch (error) {
      console.error('Error starting todo:', error)
    } finally {
      startingId = null
    }
  }
</script>

{#if modalType === 'add'}
  <AddTodoModal onClose={closeModal} onSuccess={handleModalSuccess} />
{/if}

{#if modalType === 'edit' && activeTodo}
  <EditTodoModal
    todo={activeTodo}
    onClose={closeModal}
    onSuccess={handleModalSuccess}
  />
{/if}

{#if modalType === 'delete' && activeTodo}
  <DeleteTodoModal
    todo={activeTodo}
    onClose={closeModal}
    onSuccess={handleModalSuccess}
  />
{/if}

<section class="section">
  <div class="card bg-base-200">
    <div class="card-body">
      <div class="flex items-center justify-between gap-4">
        <h2 class="card-title">Todos</h2>
        <div class="flex items-center gap-2">
          {#if groupedTodos.completed.length > 0}
            <label class="label cursor-pointer gap-2">
              <input
                type="checkbox"
                class="checkbox checkbox-sm"
                bind:checked={showCompleted}
              />
              <span class="label-text">Show completed</span>
            </label>
          {/if}
          <div class="tooltip tooltip-left" data-tip="Add a todo">
            <button
              class="btn btn-soft hover:btn-secondary"
              onclick={() => (modalType = 'add')}
            >
              <Plus size="16" />
            </button>
          </div>
        </div>
      </div>

      {#if openCount === 0 && (!showCompleted || groupedTodos.completed.length === 0)}
        <p class="text-sm text-base-content/70">
          No open todos. Add one to track overdue and upcoming work.
        </p>
      {/if}

      {#each groups as group (group.id)}
        {#if groupedTodos[group.id].length > 0}
          <div class="mt-2">
            <h3
              class="font-semibold text-sm mb-2 {group.id === 'overdue'
                ? 'text-error'
                : ''}"
            >
              {group.label}
            </h3>
            <table class="table">
              <tbody>
                {#each groupedTodos[group.id] as item (item.id)}
                  <tr class="hover:bg-base-100">
                    <td>
                      <div class="font-medium">{item.title}</div>
                      {#if item.description}
                        <div class="text-sm text-base-content/70">
                          {item.description}
                        </div>
                      {/if}
                      {#if formatTodoProject(item)}
                        <div class="text-xs text-base-content/60">
                          {formatTodoProject(item)}
                        </div>
                      {/if}
                    </td>
                    <td class="whitespace-nowrap">{formatTodoWhen(item)}</td>
                    <td class="w-0">
                      <span
                        class="tooltip tooltip-bottom"
                        data-tip={canStart(item)
                          ? 'Start'
                          : 'Edit to add a company and project'}
                      >
                        <button
                          class="btn btn-soft btn-circle"
                          disabled={!canStart(item) || startingId === item.id}
                          onclick={() => startTodo(item)}
                        >
                          <Play size="16" />
                        </button>
                      </span>
                    </td>
                    <td class="w-0">
                      <span class="tooltip tooltip-bottom" data-tip="Complete">
                        <button
                          class="btn btn-success btn-soft btn-circle"
                          onclick={() => toggleCompleted(item)}
                        >
                          <Check size="16" />
                        </button>
                      </span>
                    </td>
                    <td class="w-0">
                      <span class="tooltip tooltip-bottom" data-tip="Edit">
                        <button
                          class="btn btn-soft btn-circle btn-accent"
                          onclick={() => openEdit(item)}
                        >
                          <SquarePen size="16" />
                        </button>
                      </span>
                    </td>
                    <td class="w-0">
                      <span class="tooltip tooltip-bottom" data-tip="Delete">
                        <button
                          class="btn btn-soft btn-circle hover:btn-error"
                          onclick={() => openDelete(item)}
                        >
                          <Trash size="16" />
                        </button>
                      </span>
                    </td>
                  </tr>
                {/each}
              </tbody>
            </table>
          </div>
        {/if}
      {/each}

      {#if showCompleted && groupedTodos.completed.length > 0}
        <div class="mt-2">
          <h3 class="font-semibold text-sm mb-2">Completed</h3>
          <table class="table">
            <tbody>
              {#each groupedTodos.completed as item (item.id)}
                <tr class="hover:bg-base-100 opacity-70">
                  <td>
                    <div class="font-medium line-through">{item.title}</div>
                    {#if formatTodoProject(item)}
                      <div class="text-xs text-base-content/60">
                        {formatTodoProject(item)}
                      </div>
                    {/if}
                  </td>
                  <td class="whitespace-nowrap">{formatTodoWhen(item)}</td>
                  <td class="w-0">
                    <span class="tooltip tooltip-bottom" data-tip="Reopen">
                      <button
                        class="btn btn-soft btn-circle"
                        onclick={() => toggleCompleted(item)}
                      >
                        <Undo2 size="16" />
                      </button>
                    </span>
                  </td>
                  <td class="w-0">
                    <span class="tooltip tooltip-bottom" data-tip="Edit">
                      <button
                        class="btn btn-soft btn-circle btn-accent"
                        onclick={() => openEdit(item)}
                      >
                        <SquarePen size="16" />
                      </button>
                    </span>
                  </td>
                  <td class="w-0">
                    <span class="tooltip tooltip-bottom" data-tip="Delete">
                      <button
                        class="btn btn-soft btn-circle hover:btn-error"
                        onclick={() => openDelete(item)}
                      >
                        <Trash size="16" />
                      </button>
                    </span>
                  </td>
                </tr>
              {/each}
            </tbody>
          </table>
        </div>
      {/if}
    </div>
  </div>
</section>
