import { applyDecorators, SetMetadata, UseGuards } from '@nestjs/common';
import { FeatureGuard } from './feature.guard.js';
import type { Feature } from './features.js';

export const REQUIRED_FEATURE = 'feature:required';

/**
 * Marks a route (or controller) as belonging to a non-core module. Answers 403 FEATURE_DISABLED unless the
 * school has switched the feature on. Needs SchoolScopeGuard before it, so the school is already known.
 */
export const RequireFeature = (feature: Feature) =>
  applyDecorators(SetMetadata(REQUIRED_FEATURE, feature), UseGuards(FeatureGuard));
