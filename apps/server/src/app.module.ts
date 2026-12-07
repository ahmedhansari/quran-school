import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { CommonModule } from './common/common.module.js';
import { AuthModule } from './modules/auth/auth.module.js';
import { OrganizationsModule } from './modules/organizations/organizations.module.js';
import { SchoolsModule } from './modules/schools/schools.module.js';
import { HalaqatModule } from './modules/halaqat/halaqat.module.js';
import { PeopleModule } from './modules/people/people.module.js';
import { AccessGrantsModule } from './modules/access-grants/access-grants.module.js';
import { FeatureFlagsModule } from './modules/feature-flags/feature-flags.module.js';
import { PrismaModule } from './common/prisma/prisma.module.js';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';

@Module({
  imports: [ConfigModule.forRoot({ isGlobal: true }), PrismaModule, AuthModule, OrganizationsModule, SchoolsModule, HalaqatModule, PeopleModule, AccessGrantsModule, FeatureFlagsModule, CommonModule.forRoot()],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
