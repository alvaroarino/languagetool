/* LanguageTool, a natural language style checker
 * Copyright (C) 2026 Maladeta Studio
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 */
package org.languagetool.language.rules.oc;

import org.languagetool.Language;
import org.languagetool.UserConfig;
import org.languagetool.rules.spelling.morfologik.MorfologikSpellerRule;

import java.io.IOException;
import java.util.List;
import java.util.ResourceBundle;

/** Morfologik spelling rule built from the reproducible Aranese morphology pipeline. */
public final class MorfologikAraneseSpellerRule extends MorfologikSpellerRule {

  public MorfologikAraneseSpellerRule(ResourceBundle messages, Language language, UserConfig userConfig,
                                      List<Language> altLanguages) throws IOException {
    super(messages, language, userConfig, altLanguages);
  }

  @Override
  public String getFileName() {
    return "/oc/oc_ES_aranes.dict";
  }

  @Override
  public String getId() {
    return "MORFOLOGIK_RULE_OC_ES_ARANES";
  }
}
