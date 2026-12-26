/// The parts of the CV that the site shows.
class Cv {
  const Cv({
    required this.name,
    required this.title,
    required this.summary,
    required this.competencies,
    required this.jobs,
  });

  final String name;
  final String title;
  final String summary;
  final List<String> competencies;
  final List<Job> jobs;
}

class Job {
  const Job({required this.company, required this.role, required this.period});

  final String company;
  final String role;
  final String period;
}
