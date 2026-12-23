import { Module } from '@nestjs/common';
import { ChannelConsentsController, ExternalNotificationsController, ExternalUsageController } from './external-notifications.controller.js';
import { ExternalNotificationsService } from './external-notifications.service.js';

@Module({
  controllers: [ChannelConsentsController, ExternalNotificationsController, ExternalUsageController],
  providers: [ExternalNotificationsService],
  exports: [ExternalNotificationsService],
})
export class ExternalNotificationsModule {}
