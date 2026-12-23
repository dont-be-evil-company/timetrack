<script lang="ts">
  let { todo, onClose, onSuccess } = $props<{
    todo: DBTodo
    onClose: () => void
    onSuccess: () => void
  }>()

  async function handleConfirm() {
    const result = await window.electron.deleteTodo({ id: todo.id })
    if (result.success) {
      await onSuccess()
    }
  }
</script>

<div class="modal modal-open">
  <div class="modal-box">
    <h3 class="font-bold text-lg">Delete todo</h3>
    <p class="py-4">
      Are you sure you want to delete <strong>{todo.title}</strong>?
    </p>
    <div class="modal-action">
      <button type="button" class="btn btn-error" onclick={handleConfirm}>
        Delete
      </button>
      <button type="button" class="btn" onclick={onClose}>Cancel</button>
    </div>
  </div>
  <div
    class="modal-backdrop"
    onkeypress={(evt: KeyboardEvent) => evt.key === 'Escape' && onClose()}
    role="button"
    tabindex="0"
  ></div>
</div>
