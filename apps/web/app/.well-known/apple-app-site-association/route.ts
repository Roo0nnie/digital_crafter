import { appLinksResponse, buildAppleAppSiteAssociation } from "@/core/lib/mobile-app-links"
import { env } from "@/env"

/**
 * iOS universal links for the mobile app. 404 until MOBILE_IOS_APP_IDS is
 * set. See core/lib/mobile-app-links.ts.
 */
export const dynamic = "force-dynamic"

export function GET(): Response {
	return appLinksResponse(buildAppleAppSiteAssociation({ appIds: env.MOBILE_IOS_APP_IDS }))
}
