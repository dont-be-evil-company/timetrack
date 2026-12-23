<script lang="ts">
  import { selectedCompany, selectedProject } from '../../stores'
  import TodoFormFields from '../TodoFormFields.svelte'

  let { onClose, onSuccess } = $props<{
    onClose: () => void
    onSuccess: () => void
  }>()

  let title = $state('')
  let description = $state('')
  let startDate = $state('')
  let startTime = $state('')
  let projectId = $state($selectedProject?.id ?? '')
  let companyId = $state(
    $selectedProject?.companyId ?? $selectedCompany?.id ?? '',
  )
  let taskDefinitionId = $state('')
  let titleInput: HTMLInputElement | undefined = $state()
  let error = $state('')

  async function handleSubmit(e: Event) {
    e.preventDefault()
    if (title.trim() === '' || !companyId || !projectId) return
    const result = await window.electron.addTodo({
      title: title.trim(),
      description: description.trim() || null,
      startDate: startDate || null,
      startTime: startTime || null,
      projectId,
      companyId,
      taskDefinitionId: taskDefinitionId || null,
    })
    if (result.success) {
      await onSuccess()
      return
    }
    error = 'Could not add this todo. Choose a company, project, and task.'
  }
</script>

<div class="modal modal-open">
  <div class="modal-box">
    <h3 class="font-bold text-lg">Add todo</h3>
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
        requiredLink={true}
      />
      {#if error}
        <p class="text-error text-sm mt-4">{error}</p>
      {/if}
      <div class="modal-action">
        <button
          type="submit"
          class="btn btn-success"
          disabled={!companyId || !projectId || title.trim() === ''}
        >
          Add
        </button>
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
