import { Injectable } from "@nestjs/common"

import type { MobileVersionPolicy, PlatformVersionPolicy } from "@repo/contracts"

import { env } from "@/config/env.config"

/** The slice of configuration the policy is built from. */
export interface MobileVersionEnv {
	MOBILE_ANDROID_MIN_VERSION?: string
	MOBILE_ANDROID_LATEST_VERSION?: string
	MOBILE_ANDROID_STORE_URL?: string
	MOBILE_IOS_MIN_VERSION?: string
	MOBILE_IOS_LATEST_VERSION?: string
	MOBILE_IOS_STORE_URL?: string
}

function platformPolicy(
	minimumVersion: string | undefined,
	latestVersion: string | undefined,
	storeUrl: string | undefined
): PlatformVersionPolicy {
	return {
		minimumVersion: minimumVersion ?? null,
		latestVersion: latestVersion ?? null,
		storeUrl: storeUrl ?? null,
	}
}

export function buildVersionPolicy(config: MobileVersionEnv): MobileVersionPolicy {
	return {
		android: platformPolicy(
			config.MOBILE_ANDROID_MIN_VERSION,
			config.MOBILE_ANDROID_LATEST_VERSION,
			config.MOBILE_ANDROID_STORE_URL
		),
		ios: platformPolicy(
			config.MOBILE_IOS_MIN_VERSION,
			config.MOBILE_IOS_LATEST_VERSION,
			config.MOBILE_IOS_STORE_URL
		),
	}
}

@Injectable()
export class MobileService {
	versionPolicy(): MobileVersionPolicy {
		return buildVersionPolicy(env)
	}
}
