import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,

      /// APP BAR
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Image.asset(
              '../lib/assets/images/jinn-tv-logo.png',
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
              'Profiles allow users to have a distinct, personalized JinnTV experience, built around the movies and shows of interest to them, as well as separate watch histories. Please note that profiles are available to everyone who uses the JinnTV account. Profile users may be offered the opportunity to add an email address, phone number or other information to the profile and will be provided with notice of collection and use at the time such information is requested (the Profile Privacy Notice applies).',
            ),

            _Title('Your Choices'),
            _SubTitle('Email & Text Messages:'),
            _Paragraph(
              'If you no longer want to receive certain communications from us via email or text message, simply click the "unsubscribe" link in the email or reply STOP (or as otherwise instructed) to the text message. Please note that you cannot unsubscribe from service-related correspondence from us, such as messages relating to your account transactions.',
            ),

            _SubTitle('Push Notifications:'),
            _Paragraph(
              "You can choose to receive mobile push notifications from JinnTV. On some device operating systems, you will be automatically enrolled in the notifications. If you subsequently decide you no longer wish to receive these notifications, you can use your mobile device's settings functionality to turn them off. We also offer push notifications on certain web browsers. If you agree to receive those notifications and subsequently decide you no longer wish to receive these notifications, you can use your browser's settings to turn them off.",
            ),

            _SubTitle('Interest-Based Ads:'),
            _Paragraph(
              'Interest-based ads are online ads that are tailored to your likely interests based on your use of various apps and websites across the Internet. We will make sure these ads are not contradicting our religious values and teachings. If you are using a browser, then cookies and web beacons can be used to collect information to help determine your likely interests. If you are using a mobile device, tablet, or streaming media device that includes a resettable device identifier, then that identifier can be used to help determine your likely interests. For your choices about interest-based ads from JinnTV, please see the "Cookies and Internet Advertising" section.',
            ),

            _Title('Your Information and Rights'),
            _Paragraph(
              'You can request access to your personal information, or correct or update out-of-date or inaccurate personal information we hold about you. You may also request that we delete personal information that we hold about you. When you visit the "Account" portion of our website, you have the ability to access and update a broad range of information about your account, including your contact information, and various related information about your account (such as the content you have viewed and rated). You must be signed in to access the "Account" section. We may reject requests that are unreasonable or not required by law, including those that would be extremely impractical, could require disproportionate technical effort, or could expose us to operational risks. We may retain information as required or permitted by applicable laws and regulations, including to honor your choices, for our billing or records purposes and to fulfill the purposes described in this Privacy Statement. We take reasonable measures to destroy or de-identify personal information in a secure manner when it is no longer required.',
            ),

            _Title('Security'),
            _Paragraph(
              'We use reasonable administrative, logical, physical and managerial measures to safeguard your personal information against loss, theft and unauthorized access, use and modification. These measures are designed to provide a level of security appropriate to the risks of processing your personal information.',
            ),

            _Title('Favorable Age Groups'),
            _Paragraph(
              'You should be more than 5 years of age to subscribe to the JinnTV service. In certain jurisdictions, the age of majority may be older than 12 years, in which case, you must satisfy that age in order to become a member. Due to the standard of content at Jinn TV, no content is obscene or contains indecent dialogues or discussions. We make sure anything that we produce creates value and spreads the message we intend to send out.',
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
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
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
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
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
        style: const TextStyle(
          color: Colors.white70,
          height: 1.5,
        ),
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
          const Text('• ', style: TextStyle(fontSize: 16)),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white70, height: 1.4),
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
        style: const TextStyle(
          color: Colors.purpleAccent,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
