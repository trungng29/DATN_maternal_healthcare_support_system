import { Controller, Get, Header } from '@nestjs/common';
import { Roles } from '../auth/roles.decorator';
import { PredictionService } from './prediction.service';

@Controller('doctors/me/preterm-prediction')
@Roles('DOCTOR')
export class PredictionController {
  constructor(private readonly service: PredictionService) {}

  @Get('model')
  @Header('Cache-Control', 'no-store')
  model() {
    return this.service.model();
  }
}
