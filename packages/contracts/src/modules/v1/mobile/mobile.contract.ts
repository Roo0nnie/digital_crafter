import { oc } from "@orpc/contract"

import { MobileVersionPolicySchema } from "./mobile.schema.js"

/**
 * Mobile app API contract
 */
export const mobileContract = {
	/**
	 * Version policy (force update / update available)
	 * GET /mobile/version-policy
	 *
	 * Public: the app asks before sign-in, and an outdated build may not be
	 * able to sign in at all.
	 */
	versionPolicy: oc
		.route({
			method: "GET",
			path: "/mobile/version-policy",
			summary: "Mobile version policy",
			description:
				"Minimum and latest published mobile app versions per platform, with the store URL to update from",
			tags: ["Mobile"],
			spec: spec => ({ ...spec, security: [] }),
		})
		.output(MobileVersionPolicySchema),
}
