package org.languagetool.rules.oc;

import org.junit.Test;
import org.languagetool.rules.patterns.PatternRuleTest;

import java.io.IOException;

public class AranesePatternRuleTest extends PatternRuleTest {

  @Test
  public void testRules() throws IOException {
    runGrammarRulesFromXmlTest();
  }
}
