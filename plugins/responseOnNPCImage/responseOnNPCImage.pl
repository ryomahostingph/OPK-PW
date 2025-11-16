#########################################################################
# This software is open source, licensed under the GNU General Public
# License, version 2.
# Basically, this means that you're allowed to modify and distribute
# this software. However, if you distribute modified versions, you MUST
# also distribute the source code.
# See http://www.gnu.org/licenses/gpl.html for the full license.
#########################################################################
#
# responseOnNPCImage v2
#
# Copyright 2007 by abt123 [mod ya4ept]
#
# NOTE: This plugin meant to be use with hakore's reactOnNPC
# http://forums.openkore.com/viewtopic.php?f=34&t=1071
# http://forums.openkore.com/viewtopic.php?f=34&t=198
#
# Example (put in config.txt):
# Some server use image name as a response.
# responseOnNPCImage_equal <num | text | resp | or leave blank for disable>
# reactOnNPC talkImage text {
#	type text
#	msg_0 [Bot Check]
#	msg_1 /.*/
# }
#########################################################################

package responseOnNPCImage;

use utf8;
use strict;
use Plugins;
use FileParsers qw(parseDataFile);
use Globals qw(%config %talk);
use I18N qw(bytesToString);
use Log qw(message error);

Plugins::register('responseOnNPCImage', 'respose base on NPC Image', \&onUnload, \&onUnload);

my $cmd = Commands::register(['talkImage', 'talk response by image', \&cmdTalkImage]);
my $hooks = Plugins::addHooks(
	['packet/npc_image', \&onNPCImage],
	['packet_pre/npc_talk_number', \&onNPCTalkInput],
	['packet_pre/npc_talk_text', \&onNPCTalkInput],
	['packet/npc_talk_responses', \&onNPCResponses]
);
my $imageName;
my @NPCresponses;

# Syntax:
# '<image name>' => '<response>',
# <image name> - if you got following message 
#	[responseOnNPCImage] Image name >> "????"
# then the ???? is a <image name>.
#
# <response> - Any text that contained in NPC response choice(s) or number.
my %imageTable = (
	'bchk\bchk_0' => '0',
	'bchk\bchk_1' => '1',
	'bchk\bchk_2' => '2',
	'bchk\bchk_3' => '3',
	'bchk\bchk_4' => '4',
	'bchk\bchk_5' => '5',
	'bchk\bchk_6' => '6',
	'bchk\bchk_7' => '7',
	'bchk\bchk_8' => '8',
	'bchk\bchk_9' => '9',
	'4001' => 'PORING',
	'4002' => 'FABRE',
	'4003' => 'PUPA',
	'4004' => 'DROPS',
	'4005' => 'GHOSTRING',
	'4006' => 'LUNATIC',
	'4007' => 'PECOPECO EGG',
	'4008' => 'PICKY',
	'4009' => 'CHONCHON',
	'4010' => 'WILOW',
	'4011' => 'PICKY',
	'4012' => 'THIEF BUG EGG',
	'4013' => 'ANT EGG',
	'4014' => 'RODA FROG',
	'4015' => 'CONDOR',
	'4016' => 'THIEF BUG',
	'4017' => 'SAVAGE BABE',
	'4018' => 'RODA FROG',
	'4019' => 'HONET',
	'4020' => 'FARMILIAR',
	'4021' => 'ROCKER',
	'4022' => 'IFRIT',
	'4023' => 'DESERT WOLF BABY',
	'4024' => 'YOYO',
	'4025' => 'ELDER WILLOW',
	'4026' => 'VITATA',
	'4027' => 'ANGELING',
	'4028' => 'METALLER',
	'4029' => 'ANACONDAQ',
	'4030' => 'ORK WARRIOR',
	'4031' => 'MEGALODON',
	'4032' => 'SCORPION',
	'4033' => 'GOLEM',
	'4034' => 'HODE',
	'4035' => 'MARINE SPHERE',
	'4036' => 'MUNAK',
	'4037' => 'KOBOLD',
	'4038' => 'ARCHER SKELETON',
	'4039' => 'MARSE',
	'4040' => 'ZENORC',
	'4041' => 'DOKEBI',
	'4042' => 'PASANA',
	'4043' => 'MYST',
	'4044' => 'GHOUL',
	'4045' => 'STROUF',
	'4046' => 'MARDUK',
	'4047' => 'MARIONETTE',
	'4048' => 'SIDE WINDER',
	'4049' => 'BATHORY',
	'4050' => 'PETIT',
	'4051' => 'RHREEONI',
	'4052' => 'EDDGA',
	'4053' => 'MEDUSA',
	'4054' => 'DEVIACE',
	'4055' => 'MINOROUS',
	'4056' => 'GOLDEN BUG',
	'4057' => 'MOONLIGHT',
	'4058' => 'MISTRESS',
	'4059' => 'DRACULA',
	'4060' => 'ORC LORD',
	'4061' => 'DRAKE',
	'4062' => 'ANUBIS',
	'4063' => 'KNIGHT OF ABYSS',
	'4064' => 'DOPPELGANGER',
	'4065' => 'ORK HERO',
	'4066' => 'OSIRIS',
	'4067' => 'PECOPECO EGG',
	'4068' => 'MAYA',
	'4069' => 'BAPHOMET',
	'4070' => 'PHARAOH',
	'4071' => 'CRAB',
	'4072' => 'ANTIQUE FIRELOCK',
	'4073' => 'GRYPHON',
	'4074' => 'DARK LORD',
	'4075' => 'DARK ILLUSION',
	'4076' => 'DARK PRIEST',
	'4077' => 'DEVILING',
	'4078' => 'DULLAHAN',
	'4079' => 'DRAGON FLY',
	'4080' => 'DISGUISE',
	'4081' => 'VAGABOND WOLF',
	'4082' => 'RAYDRIC ARCHER',
	'4083' => 'LUDE',
	'4084' => 'MASTERING',
	'4085' => 'MAYA PURPLE',
	'4086' => 'MUTANT DRAGON',
	'4087' => 'MYSTELTAINN',
	'4088' => 'VIOLY',
	'4089' => 'BLAZZER',
	'4090' => 'AMON RA',
	'4091' => 'OWL DUKE',
	'4092' => 'OWL BARON',
	'4093' => 'ARCHANGELING',
	'4094' => 'ASTER',
	'4095' => 'EXECUTIONER',
	'4096' => 'ALLIGATOR',
	'4097' => 'OGRE TOOTH',
	'4098' => 'WILD ROSE',
	'4099' => 'WOOTAN SHOOTER',
	'4100' => 'INCANTATION SAMURAI',
	'4101' => 'ECLIPSE',
	'4102' => 'ZOMBIE PRISONER',
	'4103' => 'LORD OF DEATH',
	'4104' => 'CAT O NINE TAIL',
	'4105' => 'CHIMERA',
	'4106' => 'TAO GUNKA',
	'4107' => 'TURTLE GENERAL',
	'4108' => 'TOAD',
	'4109' => 'PENOMENA',
	'4110' => 'KNIGHT OF WINDSTORM',
	'4111' => 'GARM',
	'4112' => 'DARK SNAKE LORD',
	'4113' => 'RSX 0806',
	'4114' => 'YGNIZEM SENIAR',
	'4115' => 'GEMINI S58',
	'4116' => 'LORD KNIGHT SEYREN',
	'4117' => 'ASSASSIN CROSS EREMES',
	'4118' => 'WHITE SMITH HARWORD',
	'4119' => 'HIGH PRIEST MAGALETA',
	'4120' => 'HIGH WIZARD KATRINN',
	'4121' => 'SNIPER SHECIL',
	'4122' => 'BACSOJIN',
	'4123' => 'VESPER',
	'4124' => 'LADY TANEE',
	'4125' => 'HYDRO LANCER',
	'4126' => 'DETALE',
	'4127' => 'RETRIBUTION',
	'4128' => 'OBSERVATION',
	'4129' => 'SHELTER',
	'4130' => 'SOLACE',
	'4131' => 'SORROW OF THANATOS',
	'4132' => 'ODIUM OF THANATOS',
	'4133' => 'DESPERO OF THANATOS',
	'4134' => 'DOLOR OF THANATOS',
	'4135' => 'THANATOS',
	'4136' => 'KIEL',
	'4137' => 'SKEGGIOLD',
	'4138' => 'RANDGRIS',
	'4139' => 'GLOOMUNDER NIGHT',
	'4140' => 'SIROMA',
	'4141' => 'GAZETI',
	'4142' => 'KTULLANUX',
	'4143' => 'GALION',
	'4144' => 'ATROCE',
	'4145' => 'BYORGUE',
	'4146' => 'SWORD GUARDIAN',
	'4147' => 'BOW GUARDIAN',
	'4148' => 'SALAMANDER',
	'4149' => 'FALLINGBISHOP',
	'4150' => 'KASA',
	'4152' => 'NECROMANCER',
	'4153' => 'DRACO EGG',
);

sub onUnload {
	Plugins::delHooks($hooks);
	Commands::unregister($cmd);
	undef %imageTable;
	undef $imageName;
	undef @NPCresponses;
	message "responseOnNPCImage plugin unloading or reloading\n", 'success';
}

sub onNPCImage {
	my (undef, $args) = @_;
	$imageName = bytesToString($args->{npc_image});
	return unless $imageName;
	message "[responseOnNPCImage] Image name >> \"$imageName\"\n", "info";
}

sub onNPCTalkInput {
	my (undef, $args) = @_;
	$talk{ID} = $args->{ID};
}

sub onNPCResponses {
	my (undef, $args) = @_;
	my $msg = I18N::bytesToString(unpack("Z*", substr($args->{RAW_MSG}, 8)));
	@NPCresponses = ();
	my @preTalkResponses = split /:/, $msg;
	foreach my $response (@preTalkResponses) {
		$response =~ s/\^[a-fA-F0-9]{6}//g;
		push @NPCresponses, $response if ($response ne '');
	}
}

sub cmdTalkImage {
	my (undef, $args) = @_;
	my $cmd = '';

	if ($args !~ /resp|num|text/) {
		error "Syntax Error in function 'talkImage' (Talk to NPC base on NPC image)\n" .
			"Usage: talkImage <resp | num | text>\n";
		return;
	}
	if ($imageName eq '') {
		error "[responseOnNPCImage] Doesn't seen any image yet!\n";
		return;
	}
	if (defined $imageTable{$imageName} && $imageTable{$imageName} ne '') {
		if ($args eq 'num') {
			$cmd = "talk num $imageTable{$imageName}";
		} elsif ($args eq 'text') {
			$cmd = "talk text \"$imageTable{$imageName}\"";
		} elsif ($args eq 'resp') {
			message "[responseOnNPCImage] Match \"$imageTable{$imageName}\" to response list.\n", "info";
			my $i = 0;
			foreach (@NPCresponses) {
				last if ($_ =~ /$imageTable{$imageName}/i);
				$i++;
			}
			if ($i < (scalar @NPCresponses)) {
				$cmd = "talk resp $i";
			} else {
				error "[responseOnNPCImage] Can not match \"$imageTable{$imageName}\" to response list.\n";
				message "[responseOnNPCImage] You must response by yourself now!\n", "info";
			}
		}
	} else {
		if ($args eq 'num') {
			if ($config{"responseOnNPCImage_equal"} eq 'num') {
				$cmd = "talk num $imageName";
			} else {
				error "[responseOnNPCImage] Image name not equal to number.\n";
				message "[responseOnNPCImage] You must response by yourself now!\n", "info";
			}
		} elsif ($args eq 'text') {
			if ($config{"responseOnNPCImage_equal"} eq 'text') {
				$cmd = "talk text \"$imageName\"";
			} else {
				error "[responseOnNPCImage] Image name not equal to text.\n";
				message "[responseOnNPCImage] You must response by yourself now!\n", "info";
			}
		} elsif ($args eq 'resp') {
			if ($config{"responseOnNPCImage_equal"} eq 'resp') {
				message "[responseOnNPCImage] Match \"$imageName\" to response list.\n", "info";
				my $i = 0;
				foreach (@NPCresponses) {
					next unless $_;
					last if ($_ =~ /$imageName/i);
					$i++;
				}
				if ($i < (scalar @NPCresponses)) {
					$cmd = "talk resp $i";
				} else {
					error "[responseOnNPCImage] Can not match \"$imageName\" to response list.\n";
					message "[responseOnNPCImage] You must response by yourself now!\n", "info";
				}
			} else {
				error "[responseOnNPCImage] Image name not equal to response choice.\n";
				message "[responseOnNPCImage] You must response by yourself now!\n", "info";
			}
		}
	}

	if ($cmd ne '') {
		message "[responseOnNPCImage] Executing command \"$cmd\".\n", "success";
		Commands::run($cmd);
		$imageName = '';
	}
}

1;