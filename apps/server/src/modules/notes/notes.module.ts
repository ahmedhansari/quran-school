import { Module } from '@nestjs/common';
import { GuardianNotesController, NotesController } from './notes.controller.js';
import { NotesRetentionService } from './notes-retention.service.js';
import { NotesService } from './notes.service.js';

@Module({ controllers: [NotesController, GuardianNotesController], providers: [NotesService, NotesRetentionService], exports: [NotesService] })
export class NotesModule {}
