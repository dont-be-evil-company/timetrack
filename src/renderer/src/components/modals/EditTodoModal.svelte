<script lang="ts">
  import { untrack } from 'svelte'
  import TodoFormFields from '../TodoFormFields.svelte'

  let { todo, onClose, onSuccess } = $props<{
    todo: DBTodo
    onClose: () => void
    onSuccess: () => void
  }>()

  let title = $state(untrack(() => todo.title))
  let description = $state(untrack(() => todo.description || ''))
  let startDate = $state(untrack(() => todo.startDate || ''))
  let startTime = $state(
    untrack(() => (todo.startTime ? todo.startTime.slice(0, 5) : '')),
  )
  let projectId = $state(untrack(() => todo.projectId || ''))
  let companyId = $state(untrack(() => todo.companyId || ''))
  let taskDefinitionId = $state(untrack(() => todo.taskDefinitionId || ''))
  let completed = $state(untrack(() => todo.completed))
  let titleInput: HTMLInputElement | undefined = $state()
  let error = $state('')

  async function handleSubmit(e: Event) {
    e.preventDefault()
    if (title.trim() === '') return
    const result = await window.electron.editTodo({
      id: todo.id,
      title: title.trim(),
      description: description.trim() || null,
      startDate: startDate || null,
      startTime: startTime || null,
      projectId: projectId || null,
      companyId: companyId || null,
      taskDefinitionId: taskDefinitionId || null,
      completed,
    })
    if (result.success) {
      await onSuccess()
      return
    }
    error = 'Could not save this todo. Check the date, time, project, and task.'
  }
</script>

<div class="modal modal-open">
  <div class="modal-box">
    <h3 class="font-bold text-lg">Edit todo</h3>
    <form onsubmit={handleSubmit}>
      <TodoFormFields
        bind:title
        bind:description
        bind:startDate
        bind:startTime
        bind:projectId
        bind:companyId
        bind:taskDefinitionId
        bind:titleInput
      />
      <label class="label mt-4 cursor-pointer justify-start gap-3">
        <input type="checkbox" class="checkbox" bind:checked={completed} />
        <span class="label-text">Completed</span>
      </label>
      {#if error}
        <p class="text-error text-sm mt-4">{error}</p>
      {/if}
      <div class="modal-action">
        <button type="submit" class="btn btn-success">Save</button>
        <button type="button" class="btn" onclick={onClose}>Cancel</button>
      </div>
    </form>
  </div>
  <div
    class="modal-backdrop"
    onkeypress={(evt: KeyboardEvent) => evt.key === 'Escape' && onClose()}
    role="button"
    tabindex="0"
  ></div>
</div>
