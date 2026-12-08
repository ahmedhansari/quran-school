import { Module } from '@nestjs/common';
import { MushafController } from './mushaf.controller.js';
import { MushafService } from './mushaf.service.js';

@Module({ controllers: [MushafController], providers: [MushafService] })
export class MushafModule {}
