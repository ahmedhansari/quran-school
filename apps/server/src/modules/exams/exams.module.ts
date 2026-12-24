import { Module } from '@nestjs/common';
import { ExamsController, GuardianExamsController } from './exams.controller.js';
import { ExamsService } from './exams.service.js';

@Module({ controllers: [ExamsController, GuardianExamsController], providers: [ExamsService] })
export class ExamsModule {}
