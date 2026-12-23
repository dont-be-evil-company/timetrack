export type TodoGroup =
  'overdue' | 'today' | 'upcoming' | 'nodate' | 'completed'

const pad = (n: number): string => n.toString().padStart(2, '0')

export const localToday = (now: Date = new Date()): string =>
  `${now.getFullYear()}-${pad(now.getMonth() + 1)}-${pad(now.getDate())}`

export const todoDeadline = (item: DBTodo): Date | null => {
  if (!item.startDate) return null
  const [year, month, day] = item.startDate.split('-').map(Number)
  if (item.startTime) {
    const [hour, minute, second] = item.startTime.split(':').map(Number)
    return new Date(year, month - 1, day, hour, minute, second || 0)
  }
  return new Date(year, month - 1, day, 23, 59, 59, 999)
}

export const todoGroup = (item: DBTodo, now: Date = new Date()): TodoGroup => {
  if (item.completed) return 'completed'
  if (!item.startDate) return 'nodate'
  const deadline = todoDeadline(item)
  if (deadline && now.getTime() > deadline.getTime()) return 'overdue'
  if (item.startDate === localToday(now)) return 'today'
  return 'upcoming'
}

export const formatTodoWhen = (item: DBTodo): string => {
  if (!item.startDate) return 'No date'
  if (item.startTime) return `${item.startDate} ${item.startTime.slice(0, 5)}`
  return item.startDate
}

export const formatTodoProject = (item: DBTodo): string | null => {
  if (item.companyName && item.projectName) {
    return `${item.companyName} · ${item.projectName}`
  }
  if (item.projectName) return item.projectName
  if (item.companyName) return item.companyName
  return null
}
