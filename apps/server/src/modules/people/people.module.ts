import { Module } from '@nestjs/common';
import { PeopleController, StaffController } from './people.controller.js';
import { PeopleService } from './people.service.js';

@Module({ controllers: [PeopleController, StaffController], providers: [PeopleService] })
export class PeopleModule {}
