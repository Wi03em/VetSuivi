import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

class ConsultationAiService {
  final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-3.8-flash',
    generationConfig: GenerationConfig(
      responseMimeType: 'application/json',
      responseSchema: Schema.object(
        properties: {
          'symptoms': Schema.string(),
          'diagnosis': Schema.string(),
          'treatment': Schema.string(),
          'notes': Schema.string(),
        },
      ),
    ),
  );

  Future<Map<String, String>> extractConsultationFields(
    String transcript,
  ) async {
    if (transcript.trim().isEmpty) {
      throw ArgumentError('The consultation transcript is empty.');
    }

    final prompt =
        '''
You are an assistant that organizes veterinary consultation dictations.

Extract information from the following veterinarian's transcript into four fields:

1. symptoms: Symptoms and observations explicitly mentioned.
2. diagnosis: Diagnosis explicitly stated by the veterinarian.
3. treatment: Treatment, medication, or care explicitly prescribed or mentioned.
4. notes: Other relevant information that does not fit the previous fields.

STRICT RULES:
- Extract only information explicitly stated in the transcript.
- Never invent symptoms, diagnoses, medications, or treatments.
- Never make your own medical diagnosis or recommendations.
- If a field is not mentioned or is uncertain, return an empty string.
- Preserve the original meaning and language of the veterinarian.
- Do not add explanations outside the JSON object.

TRANSCRIPT:
$transcript
''';

    final response = await _model.generateContent([Content.text(prompt)]);

    final responseText = response.text;

    if (responseText == null || responseText.trim().isEmpty) {
      throw Exception('Gemini returned an empty response.');
    }

    final decoded = jsonDecode(responseText);

    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Invalid consultation response format.');
    }

    return {
      'symptoms': decoded['symptoms']?.toString() ?? '',
      'diagnosis': decoded['diagnosis']?.toString() ?? '',
      'treatment': decoded['treatment']?.toString() ?? '',
      'notes': decoded['notes']?.toString() ?? '',
    };
  }
}
