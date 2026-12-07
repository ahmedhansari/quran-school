import { Module } from '@nestjs/common';
import { EnrollmentsController, HalaqatController, SectionsController } from './halaqat.controller.js';
import { HalaqatService } from './halaqat.service.js';

@Module({ controllers: [SectionsController, HalaqatController, EnrollmentsController], providers: [HalaqatService] })
export class HalaqatModule {}
