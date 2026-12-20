import { Module } from '@nestjs/common';
import { SchoolLogoController } from './school-logo.controller.js';
import { SchoolLogoService } from './school-logo.service.js';
import { SchoolsController } from './schools.controller.js';
import { SchoolsService } from './schools.service.js';

@Module({ controllers: [SchoolsController, SchoolLogoController], providers: [SchoolsService, SchoolLogoService] })
export class SchoolsModule {}
