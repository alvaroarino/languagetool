/* LanguageTool, a natural language style checker
 * Copyright (C) 2026 Maladeta Studio
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 */
package org.languagetool.tagging.oc;

import org.languagetool.tagging.BaseTagger;

import java.util.Locale;

/** Dictionary-based Aranese part-of-speech tagger. */
public final class AraneseTagger extends BaseTagger {

  public AraneseTagger() {
    super("/oc/aranese.dict", new Locale("oc", "ES", "aranes"));
  }
}
