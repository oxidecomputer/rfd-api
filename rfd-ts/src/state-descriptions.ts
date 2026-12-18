/*
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, you can obtain one at https://mozilla.org/MPL/2.0/.
 *
 * Copyright Oxide Computer Company
 */

// Also embedded by rfd-processor for the header of RFD PDFs.
import descriptions from './state-descriptions.json'

/**
 * A one or two sentence description of what the given RFD state means, or
 * `undefined` for an unknown state.
 */
export function stateDescription(state: string): string | undefined {
  const key = state.trim().toLowerCase()
  return Object.hasOwn(descriptions, key)
    ? descriptions[key as keyof typeof descriptions] || undefined
    : undefined
}
