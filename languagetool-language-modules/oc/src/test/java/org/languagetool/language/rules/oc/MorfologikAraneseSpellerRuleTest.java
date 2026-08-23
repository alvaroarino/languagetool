package org.languagetool.language.rules.oc;

import org.junit.Test;
import org.languagetool.JLanguageTool;
import org.languagetool.TestTools;
import org.languagetool.language.Aranese;
import org.languagetool.rules.RuleMatch;

import java.io.IOException;
import java.util.Collections;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

public class MorfologikAraneseSpellerRuleTest {

  @Test
  public void testMorfologikSpeller() throws IOException {
    Aranese language = new Aranese();
    MorfologikAraneseSpellerRule rule = new MorfologikAraneseSpellerRule(
      TestTools.getMessages("en"), language, null, Collections.emptyList());
    JLanguageTool lt = new JLanguageTool(language);

    assertEquals(0, rule.match(lt.getAnalyzedSentence("Eth gojat pòrte era husta.")).length);
    RuleMatch[] matches = rule.match(lt.getAnalyzedSentence("Eth gojta pòrte era husta."));
    assertEquals(1, matches.length);
    assertTrue(matches[0].getSuggestedReplacements().contains("gojat"));
  }
}
