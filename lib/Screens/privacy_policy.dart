import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      /// APP BAR
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Image.asset(
              'assets/images/jinn-tv-logo.png',
              height: 26,
            ),
            const SizedBox(width: 8),
            const Text(''),
          ],
        ),
      ),

      /// BODY
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            _Title('Privacy Policy'),

            _Paragraph(
              'This Privacy Statement explains our practices, including your choices, regarding the collection, use, and disclosure of certain information, including your personal information, by the Ishara Foundation ("JinnTV") in connection with our services.',
            ),

            _Title('Contacting Us'),
            _Paragraph(
              'If you have general questions about your account or how to contact customer service for assistance, please visit our online help center at ',
            ),
            _Email('salam@jinntv.com'),
            _Paragraph(
              'For questions specifically about this Privacy Statement, or our use of your personal information, cookies or similar technologies, please contact our Data Protection Officer/Privacy Office by email at ',
            ),
            _Email('privacy@jinntv.com'),
            _Paragraph(
              'The data controller of your personal information is Ishara Foundation. Please note that if you contact us to assist you, for your safety and ours we may need to authenticate your identity before fulfilling your request.',
            ),

            _Title('Collection of Information'),
            _Paragraph(
              'We receive and store information about you such as:',
            ),

            _SubTitle('Information you provide to us:'),
            _Paragraph(
              'We collect information you provide to us which includes your name, email address, date of birth, and telephone number. We collect this information in a number of ways, including when you enter it while using our service or interact with our customer service.',
            ),

            _SubTitle('Information we collect automatically:'),
            _Bullet('Your activity on the JinnTV service such as title selections, shows watched and search queries.'),
            _Bullet('Customer service interactions including call logs and chat transcripts.'),
            _Bullet('Device and software characteristics, IP address and connection type.'),
            _Bullet('Information collected via cookies, web beacons and advertising technologies.'),

            _Title('Use of Information'),
            _Paragraph(
              'We use information to provide, analyze, administer, enhance and personalize our services and marketing efforts, process registrations and payments, and communicate with you.',
            ),

            _Bullet('Provide personalized content and recommendations.'),
            _Bullet('Improve user experience and service performance.'),
            _Bullet('Send service-related communications and promotional updates.'),

            _Title('Access to Account and Profiles'),
            _SubTitle('"Remember me" Function:'),
            _Paragraph(
              'For ease of access to your account, you can use the "Remember me on this device" function when you log in to the website. This function uses technology that enables us to provide direct account access and to help administer the JinnTV service without requiring reentry of any password or other user identification when your browser revisits the service.',
            ),

            _SubTitle('Profiles:'),
            _Paragraph(
              'Profiles allow users to have a distinct, personalized JinnTV experience, built around the movies and shows of interest to them, as well as separate watch histories.',
            ),

            _Title('Your Choices'),
            _SubTitle('Email & Text Messages:'),
            _Paragraph(
              'If you no longer want to receive certain communications from us via email or text message, simply click the "unsubscribe" link in the email or reply STOP.',
            ),

            _SubTitle('Push Notifications:'),
            _Paragraph(
              'You can choose to receive mobile push notifications from JinnTV. You can turn them off from device settings.',
            ),

            _Title('Security'),
            _Paragraph(
              'We use reasonable administrative, logical, physical and managerial measures to safeguard your personal information.',
            ),
          ],
        ),
      ),
    );
  }
}

/// --------- REUSABLE WIDGETS ---------

class _Title extends StatelessWidget {
  final String text;
  const _Title(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }
}

class _SubTitle extends StatelessWidget {
  final String text;
  const _SubTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  final String text;
  const _Paragraph(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(height: 1.5),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _Email extends StatelessWidget {
  final String email;
  const _Email(this.email);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        email,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
