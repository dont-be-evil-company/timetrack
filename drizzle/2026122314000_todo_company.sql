-- Migration: optional company link on todos, including companies with no projects
ALTER TABLE Todo ADD COLUMN companyId INTEGER REFERENCES Company(id) ON DELETE SET NULL;
UPDATE Todo
SET companyId = (
  SELECT Project.companyId FROM Project WHERE Project.id = Todo.projectId
)
WHERE projectId IS NOT NULL;
