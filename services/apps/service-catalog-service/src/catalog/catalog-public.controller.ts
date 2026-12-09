import { Controller, Get, Param, ParseUUIDPipe, Query } from '@nestjs/common';
import { Public } from '../auth/public.decorator';
import { CatalogService } from './catalog.service';
import { EligibilityQueryDto, ListServicesQueryDto } from './dto';

@Public()
@Controller()
export class CatalogPublicController {
  constructor(private readonly service: CatalogService) {}

  @Get('services')
  listServices(@Query() query: ListServicesQueryDto) {
    return this.service.listPublicServices(query);
  }

  @Get('services/:idOrSlug')
  getService(@Param('idOrSlug') idOrSlug: string) {
    return this.service.getPublicService(idOrSlug);
  }

  @Get('services/:serviceId/estimate')
  async estimateService(
    @Param('serviceId', ParseUUIDPipe) serviceId: string,
    @Query() query: EligibilityQueryDto,
  ) {
    const { data } = await this.service.resolveEligibility(serviceId, query);
    return {
      data: {
        basePrice: {
          amountMinor: data.basePrice.amountMinor,
          currency: data.basePrice.currency,
        },
        doctorRankSurcharge: data.doctorRankSurcharge && {
          amountMinor: data.doctorRankSurcharge.amountMinor,
          currency: data.doctorRankSurcharge.currency,
        },
        estimatedTotal: data.estimatedTotal,
      },
    };
  }

  @Get('categories')
  listCategories() {
    return this.service.listPublicCategories();
  }

  @Get('filters')
  filters() {
    return this.service.getFilters();
  }
}
