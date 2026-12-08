import { Controller, Get, Headers, Param, Res } from '@nestjs/common';
import { MushafService } from './mushaf.service.js';

type Res = { setHeader(k: string, v: string): void; status(c: number): unknown; type(t: string): unknown; send(b?: string): unknown };

/** Public reference data (no school data): any signed-in user may read it. */
@Controller('mushaf')
export class MushafController {
  constructor(private readonly service: MushafService) {}

  @Get('editions')
  editions() {
    return this.service.editions();
  }

  @Get('editions/:code/bundle')
  async bundle(@Param('code') code: string, @Headers('if-none-match') ifNoneMatch: string | undefined, @Res() res: Res) {
    const { json, etag } = await this.service.bundle(code);
    res.setHeader('ETag', etag);
    res.setHeader('Cache-Control', 'private, max-age=0, must-revalidate');
    if (ifNoneMatch === etag) {
      res.status(304);
      res.send();
      return;
    }
    res.type('application/json');
    res.send(json);
  }
}
