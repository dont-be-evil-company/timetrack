-- Migration: optional task definition link so todos can be started as tasks
ALTER TABLE Todo ADD COLUMN taskDefinitionId INTEGER REFERENCES TaskDefinition(id) ON DELETE SET NULL;
